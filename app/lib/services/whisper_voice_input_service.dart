import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'api_service.dart';

/// Captures audio locally, then asks the backend's Marathi Whisper endpoint to
/// transcribe it. This avoids Android's device-specific English fallback.
class WhisperVoiceInputService extends ChangeNotifier {
  WhisperVoiceInputService._();
  static final WhisperVoiceInputService instance = WhisperVoiceInputService._();

  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _amplitude;
  Completer<String?>? _pending;
  bool _listening = false;
  double _level = 0;
  String _partial = '';

  bool get isListening => _listening;
  double get level => _level;
  String get partialTranscript => _partial;

  Future<bool> hasPermission() async {
    try {
      return await _recorder.hasPermission();
    } catch (error) {
      debugPrint('Audio recorder setup failed: $error');
      return false;
    }
  }

  /// Starts recording. The returned future resolves when [stop] submits the
  /// clip to Whisper, or [cancel] discards it.
  Future<String?> listen() async {
    if (!await hasPermission()) return null;
    if (_listening) await cancel();

    _partial = '';
    _level = 0;
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}${Platform.pathSeparator}'
        'spnf-${DateTime.now().millisecondsSinceEpoch}.m4a';
    _pending = Completer<String?>();

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        sampleRate: 16000,
        numChannels: 1,
        bitRate: 32000,
      ),
      path: path,
    );
    _listening = true;
    _amplitude = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 120))
        .listen((amplitude) {
      _level = ((amplitude.current + 60) / 60).clamp(0.0, 1.0);
      notifyListeners();
    });
    notifyListeners();
    return _pending!.future;
  }

  /// Stops recording and sends the clip for Marathi transcription.
  Future<void> stop() async {
    if (!_listening) return;
    final path = await _recorder.stop();
    _listening = false;
    _level = 0;
    await _amplitude?.cancel();
    _amplitude = null;
    _partial = 'Transcribing Marathi…';
    notifyListeners();

    try {
      if (path == null) throw Exception('Recording was unavailable.');
      final text = await ApiService.instance.transcribeMarathi(path);
      _pending?.complete(text);
    } catch (error) {
      debugPrint('Whisper transcription failed: $error');
      _pending?.complete(null);
    } finally {
      if (path != null) {
        try {
          await File(path).delete();
        } catch (_) {
          // The temporary clip may already have been cleared by Android.
        }
      }
      _partial = '';
      _pending = null;
      notifyListeners();
    }
  }

  Future<void> cancel() async {
    if (_listening) await _recorder.cancel();
    await _amplitude?.cancel();
    _amplitude = null;
    _listening = false;
    _level = 0;
    _partial = '';
    _pending?.complete(null);
    _pending = null;
    notifyListeners();
  }
}
