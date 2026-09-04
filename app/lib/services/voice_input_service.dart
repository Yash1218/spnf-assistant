import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why voice input is not currently usable, if it isn't.
enum VoiceInputBlocker {
  /// Ready to listen.
  none,

  /// The user denied (or has not yet granted) microphone access.
  noPermission,

  /// No speech recognition service on this device.
  unavailable,

  /// Recognition exists but not for the requested language; English is used.
  languageMissing,
}

/// Speech-to-text via Android's native recognizer.
///
/// The mirror image of SpeechService, and it carries the same warning: Marathi
/// availability is device-dependent, so nothing here may assume `mr-IN` works.
///
/// One difference that matters: **this needs a network connection.** Android's
/// SpeechRecognizer is cloud-backed unless the user has downloaded on-device
/// language packs. So voice input cannot work in the offline Learn tab, and the
/// UI must not offer it there.
class VoiceInputService extends ChangeNotifier {
  VoiceInputService._();
  static final VoiceInputService instance = VoiceInputService._();

  final SpeechToText _speech = SpeechToText();

  bool _available = false;
  bool _initialised = false;
  bool _listening = false;
  double _level = 0;
  String _partial = '';

  bool get isListening => _listening;
  bool get isAvailable => _available;

  /// Live microphone level, 0..1, for the listening animation. Purely visual,
  /// but it is the only feedback a non-reader gets that the app is hearing
  /// them at all — worth having.
  double get level => _level;

  /// Words recognised so far, updated as the user speaks.
  String get partialTranscript => _partial;

  /// Set up the recogniser and request microphone permission.
  /// Safe to call repeatedly.
  Future<bool> init() async {
    if (_initialised) return _available;

    try {
      _available = await _speech.initialize(
        onStatus: (status) {
          // 'done' and 'notListening' both mean the mic has closed.
          final listening = status == 'listening';
          if (listening != _listening) {
            _listening = listening;
            notifyListeners();
          }
        },
        onError: (error) {
          debugPrint('STT error: ${error.errorMsg} (permanent: ${error.permanent})');
          _listening = false;
          notifyListeners();
        },
        // The plugin requests RECORD_AUDIO as part of initialize().
        debugLogging: false,
      );
    } catch (error) {
      debugPrint('STT init failed: $error');
      _available = false;
    }

    _initialised = true;
    notifyListeners();
    return _available;
  }

  /// Why voice input can't run right now, if it can't.
  Future<VoiceInputBlocker> blockerFor(String lang) async {
    final ok = await init();
    if (!ok) {
      // initialize() returns false both for "no recogniser" and for "permission
      // denied". hasPermission separates them so the message can be accurate —
      // "grant the mic" and "your phone can't do this" need different actions.
      final hasPermission = await _speech.hasPermission;
      return hasPermission
          ? VoiceInputBlocker.unavailable
          : VoiceInputBlocker.noPermission;
    }
    return await _supportsLocale(lang)
        ? VoiceInputBlocker.none
        : VoiceInputBlocker.languageMissing;
  }

  String _localeFor(String lang) => lang == 'mr' ? 'mr_IN' : 'en_IN';

  Future<bool> _supportsLocale(String lang) async {
    try {
      final locales = await _speech.locales();
      final wanted = _localeFor(lang).toLowerCase().replaceAll('-', '_');
      return locales.any(
        (l) => l.localeId.toLowerCase().replaceAll('-', '_') == wanted,
      );
    } catch (error) {
      debugPrint('STT locale check failed: $error');
      return false;
    }
  }

  /// Listen until the user stops speaking, then return what was heard.
  ///
  /// Returns null if nothing was recognised — the caller must treat that as
  /// "say that again", never as an empty question.
  Future<String?> listen({required String lang}) async {
    if (!await init()) return null;
    if (_listening) await stop();

    // Fall back to English recognition rather than refusing: a Marathi speaker
    // whose phone lacks mr_IN is still better served by an attempt than by a
    // dead button. The caller warns them first.
    final supported = await _supportsLocale(lang);
    final localeId = supported ? _localeFor(lang) : _localeFor('en');

    _partial = '';
    _level = 0;

    final completer = <String>[];
    var settled = false;

    await _speech.listen(
      onResult: (result) {
        _partial = result.recognizedWords;
        notifyListeners();
        if (result.finalResult && !settled) {
          settled = true;
          completer.add(result.recognizedWords);
        }
      },
      onSoundLevelChange: (level) {
        // Reported roughly in the range -2..10; normalise for the animation.
        _level = ((level + 2) / 12).clamp(0.0, 1.0);
        notifyListeners();
      },
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        partialResults: true,
        cancelOnError: true,
        // Farmers describing a problem pause mid-sentence. The default cut-off
        // is short enough to truncate them, which produces a half-question and
        // a confusing answer.
        listenMode: ListenMode.dictation,
        // Generous: 4s of silence before deciding they have finished, and a
        // 30s ceiling so a stuck mic cannot hold the session open.
        pauseFor: const Duration(seconds: 4),
        listenFor: const Duration(seconds: 30),
      ),
    );

    // Wait for a final result, the pause timeout, or the overall limit.
    final deadline = DateTime.now().add(const Duration(seconds: 32));
    while (!settled && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!_speech.isListening && _partial.isNotEmpty) break;
      if (!_speech.isListening && !settled && _partial.isEmpty) break;
    }

    await stop();

    final text = (completer.isNotEmpty ? completer.first : _partial).trim();
    _partial = '';
    _level = 0;
    notifyListeners();

    return text.isEmpty ? null : text;
  }

  Future<void> stop() async {
    if (_speech.isListening) await _speech.stop();
    _listening = false;
    _level = 0;
    notifyListeners();
  }

  Future<void> cancel() async {
    if (_speech.isListening) await _speech.cancel();
    _listening = false;
    _level = 0;
    _partial = '';
    notifyListeners();
  }
}
