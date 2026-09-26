import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/article.dart';

/// Result of asking the assistant a question.
class AskResult {
  final String answer;
  final List<ArticleRef> sources;
  final bool outOfScope;
  final bool cached;
  final bool isError;

  const AskResult({
    required this.answer,
    this.sources = const [],
    this.outOfScope = false,
    this.cached = false,
    this.isError = false,
  });
}

/// Talks to the SPNF backend.
///
/// The AI path is the ONLY part of the app that needs a connection. Every
/// failure here must degrade into a clear message pointing the user at the
/// offline Learn tab — never a raw exception or a silent hang.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  /// Where the backend lives.
  ///
  /// Defaults to localhost, which works on a physical phone via
  /// `adb reverse tcp:3000 tcp:3000` — the normal development setup here.
  ///
  /// It deliberately does NOT default to 10.0.2.2 (the Android emulator's
  /// alias for the host machine). That address is unreachable from a real
  /// device, and the failure is indistinguishable from being offline: the app
  /// just says "no internet" while the phone is plainly online. Forgetting
  /// --dart-define on one build is enough to cause it, so the default is now
  /// the one that works on the device we actually test on.
  ///
  /// Override at build time:
  ///
  ///   flutter run   --dart-define=API_BASE=http://192.168.1.5:3000
  ///   flutter build apk --dart-define=API_BASE=https://your-server
  ///
  /// A release APK for real users MUST pass a reachable public URL — neither
  /// localhost nor a LAN address will work on someone else's phone.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'http://localhost:3000',
  );

  /// Generous, because the Gemini free tier's latency is wildly variable.
  ///
  /// Measured on the same request, same config, minutes apart: 2s, then 35s,
  /// then 59s. That is queueing on Google's shared free capacity, not
  /// something we control. A 30s timeout looked reasonable and silently failed
  /// perfectly good requests.
  ///
  /// The real fix for a demo is the server-side answer cache — a pre-cached
  /// question returns in ~1ms and never touches the API. See
  /// docs/03_Cost_And_Billing.md.
  static const Duration _timeout = Duration(seconds: 90);

  /// After this long, the UI should say something rather than look frozen.
  static const Duration slowThreshold = Duration(seconds: 6);

  /// Conversation history, so follow-up questions keep context.
  /// The API is stateless — the client owns this.
  final List<Map<String, String>> _history = [];

  void clearHistory() => _history.clear();

  /// [source] is "voice" or "text" — recorded server-side so a refusal caused
  /// by a bad transcription can be told apart from one caused by a gap in the
  /// knowledge base. Without it, both look identical in the logs.
  Future<AskResult> ask(String question,
      {String source = 'text', String? lang}) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/ask'),
            headers: {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode({
              'question': question,
              'history': _history,
              'source': source,
              if (lang != null) 'lang': lang,
            }),
          )
          .timeout(_timeout);

      // Decode explicitly as UTF-8: Marathi arrives as multi-byte sequences and
      // response.body guesses latin-1 when the charset header is absent.
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

      if (response.statusCode != 200) {
        return AskResult(
          answer: (data['message'] as String?) ?? 'Something went wrong.',
          isError: true,
        );
      }

      final answer = data['answer'] as String;
      _history
        ..add({'role': 'user', 'content': question})
        ..add({'role': 'assistant', 'content': answer});
      // Keep the history bounded — long histories cost tokens on every call.
      while (_history.length > 12) {
        _history.removeAt(0);
      }

      return AskResult(
        answer: answer,
        sources: ((data['sources'] as List?) ?? const [])
            .map((e) => ArticleRef.fromJson(e as Map<String, dynamic>))
            .toList(),
        outOfScope: data['outOfScope'] as bool? ?? false,
        cached: data['cached'] as bool? ?? false,
      );
    } on SocketException {
      return const AskResult(
        answer: '__OFFLINE__',
        isError: true,
      );
    } catch (error) {
      return AskResult(answer: error.toString(), isError: true);
    }
  }

  /// Sends a short recording to the backend's Marathi Whisper endpoint.
  /// The API key stays on the backend; the APK never contains it.
  Future<String?> transcribeMarathi(String audioPath, {String lang = 'mr'}) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/transcribe'),
      );
      request.files.add(
        await http.MultipartFile.fromPath('audio', audioPath),
      );
      request.fields['lang'] = lang;
      final streamed =
          await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 45));
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        throw Exception(
            (data['message'] as String?) ?? 'Voice transcription failed.');
      }
      return (data['text'] as String?)?.trim();
    } on SocketException {
      return null;
    }
  }

  /// Quick reachability check, used to grey out the chat input when offline.
  Future<bool> hostedVoiceAvailable() async {
    final response = await http.get(Uri.parse('$baseUrl/api/health')).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) throw Exception('Backend unavailable');
    return (jsonDecode(response.body) as Map<String, dynamic>)['transcriptionConfigured'] == true;
  }

  Future<bool> isReachable() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
