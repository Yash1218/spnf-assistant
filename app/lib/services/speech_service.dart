import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Whether the device can actually speak a given language.
enum VoiceStatus {
  /// The language is installed and ready.
  ready,

  /// The engine exists but this language's voice data is not installed.
  /// The user has to download it in Android settings.
  needsDownload,

  /// No usable TTS engine at all.
  unavailable,
}

/// Text-to-speech, wrapping the device's native engine.
///
/// Marathi support is real but **device-dependent**: Android delegates to the
/// Google TTS engine, and the Marathi voice pack is a separate download that
/// is usually absent unless the user has set a Marathi device locale. So every
/// path here has to degrade gracefully — never assume `mr-IN` works, and never
/// fail silently, because a user who cannot read has no way to tell whether
/// nothing happened or the app is broken.
class SpeechService extends ChangeNotifier {
  SpeechService._();
  static final SpeechService instance = SpeechService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialised = false;

  /// Which utterance is currently playing, so only that widget shows a
  /// stop button. Null when nothing is speaking.
  String? _speakingId;
  String? get speakingId => _speakingId;
  bool get isSpeaking => _speakingId != null;

  final Map<String, VoiceStatus> _statusCache = {};

  Future<void> _init() async {
    if (_initialised) return;

    // Android needs this or a second speak() call can overlap the first.
    if (Platform.isAndroid) {
      await _tts.awaitSpeakCompletion(true);
    }
    await _tts.setSpeechRate(0.45); // Slower than default: farming instructions
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _tts.setCompletionHandler(() {
      _speakingId = null;
      notifyListeners();
    });
    _tts.setCancelHandler(() {
      _speakingId = null;
      notifyListeners();
    });
    _tts.setErrorHandler((message) {
      debugPrint('TTS error: $message');
      _speakingId = null;
      notifyListeners();
    });

    _initialised = true;
  }

  String _localeFor(String lang) => lang == 'mr' ? 'mr-IN' : 'en-IN';

  /// Whether [lang] can be spoken on this device. Cached — the platform call
  /// is slow enough to be visible if made on every widget build.
  Future<VoiceStatus> statusFor(String lang) async {
    if (_statusCache.containsKey(lang)) return _statusCache[lang]!;
    await _init();

    VoiceStatus status;
    try {
      final locale = _localeFor(lang);
      final available = await _tts.isLanguageAvailable(locale);

      if (available == true) {
        status = VoiceStatus.ready;
      } else {
        // The engine responded but lacks this language. On Android that
        // usually means the voice pack simply is not downloaded.
        final languages = await _tts.getLanguages;
        status = (languages is List && languages.isNotEmpty)
            ? VoiceStatus.needsDownload
            : VoiceStatus.unavailable;
      }
    } catch (error) {
      debugPrint('TTS availability check failed: $error');
      status = VoiceStatus.unavailable;
    }

    _statusCache[lang] = status;
    return status;
  }

  /// Speak [text]. [id] identifies the utterance so the UI knows which item
  /// is playing. Calling again while speaking stops the current utterance
  /// first — tapping a second article should switch, not overlap.
  Future<void> speak({
    required String id,
    required String text,
    required String lang,
  }) async {
    await _init();
    if (text.trim().isEmpty) return;

    if (_speakingId != null) {
      await stop();
      // Tapping the same button again means "stop", not "restart".
      if (_speakingId == id) return;
    }

    final status = await statusFor(lang);
    // Fall back to English rather than staying silent: a Marathi speaker with
    // no Marathi voice pack is better served by an English reading than by a
    // button that appears to do nothing.
    final locale =
        status == VoiceStatus.ready ? _localeFor(lang) : _localeFor('en');

    try {
      await _tts.setLanguage(locale);
      _speakingId = id;
      notifyListeners();
      await _tts.speak(text);
    } catch (error) {
      debugPrint('TTS speak failed: $error');
      _speakingId = null;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _tts.stop();
    _speakingId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
