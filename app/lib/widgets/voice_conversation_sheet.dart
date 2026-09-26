import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../services/api_service.dart';
import '../services/speech_service.dart';
import '../services/speech_text.dart';
import '../services/voice_input_service.dart';
import '../services/voice_turn_detector.dart';
import 'app_brand.dart';

/// One visible, cancellable session. Listening and playback never overlap.
class VoiceConversationSheet extends StatefulWidget {
  const VoiceConversationSheet({super.key, required this.lang, required this.onTurn});
  final String lang;
  final void Function(String, AskResult) onTurn;
  @override
  State<VoiceConversationSheet> createState() => _VoiceConversationState();
}

class _VoiceConversationState extends State<VoiceConversationSheet> with WidgetsBindingObserver {
  final _recorder = AudioRecorder();
  bool _ended = false;
  bool _running = true;
  bool _speaking = false;
  bool _recording = false;
  bool _manualSubmit = false;
  bool _canSpeak = true;
  double _level = 0;
  String _status = '';
  String _transcript = '';
  Completer<void>? _stopRecording;
  bool get mr => widget.lang == 'mr';
  void _show(String text) { if (mounted && !_ended) setState(() => _status = text); }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) _end();
  }

  Future<String?> _record() async {
    final dir = await getTemporaryDirectory();
    if (_ended) return null;
    final path = '${dir.path}/spnf-voice-${DateTime.now().microsecondsSinceEpoch}.wav';
    final done = Completer<void>();
    _stopRecording = done;
    StreamSubscription<Amplitude>? levels;
    Timer? clock;
    try {
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),path: path);
      if (_ended) return null;
      _manualSubmit = false;
      setState(() { _recording = true; _level = 0; });
      final detector = VoiceTurnDetector(DateTime.now());
      levels = _recorder.onAmplitudeChanged(const Duration(milliseconds: 150)).listen((value) {
        detector.add(value.current, DateTime.now());
        if (mounted && !_ended) {
          setState(() => _level = value.current.isFinite
              ? ((value.current + 65) / 50).clamp(0.0, 1.0) : 0);
        }
      });
      clock = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (detector.shouldSubmit(DateTime.now()) && !done.isCompleted) done.complete();
      });
      await done.future;
      await _recorder.stop();
      if (mounted && !_ended) setState(() => _recording = false);
      if (_ended || (!detector.heardSpeech && !_manualSubmit)) return null;
      _show(mr ? 'तुमचे बोलणे समजून घेत आहे…' : 'Transcribing…');
      return await ApiService.instance.transcribeMarathi(path, lang: widget.lang);
    } finally {
      clock?.cancel();
      await levels?.cancel();
      await _recorder.cancel();
      _stopRecording = null;
      if (mounted && !_ended) setState(() { _recording = false; _level = 0; });
      try { await File(path).delete(); } catch (_) {}
    }
  }

  Future<void> _run() async {
    try {
      _show(mr ? 'आवाज सुरू करत आहे…' : 'Starting voice…');
      _canSpeak = await SpeechService.instance.statusFor(widget.lang).timeout(const Duration(seconds: 8),
          onTimeout: () => VoiceStatus.unavailable) == VoiceStatus.ready;
      final hosted = await ApiService.instance.hostedVoiceAvailable();
      if (_ended) return;
      if (hosted) {
        if (!await _recorder.hasPermission()) { _show(mr ? 'मायक्रोफोनची परवानगी द्या.' : 'Allow microphone access.'); return; }
      } else {
        final blocker = await VoiceInputService.instance.blockerFor(widget.lang);
        if (blocker != VoiceInputBlocker.none) {
          _show(mr ? 'या फोनवर मराठी आवाज ओळख उपलब्ध नाही. फोनची भाषा/मायक्रोफोन सेटिंग तपासा किंवा होस्टेड आवाज सेवा सुरू करा.' : 'Speech recognition is unavailable for this language. Check microphone/language settings or enable hosted transcription.');
          return;
        }
      }
      while (!_ended && mounted) {
        _show(mr ? 'बोला… थांबल्यावर उत्तर मिळेल.' : 'Speak… pause when you finish.');
        final heard = hosted ? await _record() : await VoiceInputService.instance.listen(lang: widget.lang);
        if (_ended || !mounted) break;
        if (heard == null || heard.trim().isEmpty) { _show(mr ? 'आवाज समजला नाही. पुन्हा बोला आणि “आता पाठवा” दाबा.' : 'No speech recognised. Retry, speak and tap “Send now”.'); break; }
        setState(() => _transcript = heard);
        _show(mr ? 'उत्तर तयार करत आहे…' : 'Preparing an answer…');
        final result = await ApiService.instance.ask(heard, lang: widget.lang, source: 'voice');
        if (_ended || !mounted) break;
        widget.onTurn(heard, result);
        setState(() => _transcript = result.answer);
        if (result.isError) { _show(mr ? 'कृपया पुन्हा प्रयत्न करा.' : 'Please try again.'); break; }
        if (!_canSpeak) {
          _show(mr ? 'उत्तर खाली दिसते. वाचून ऐकण्यासाठी फोनच्या Text-to-speech सेटिंगमध्ये मराठी आवाज सुरू करा.' : 'Your answer is shown below. Enable an English text-to-speech voice on your phone to hear it.');
          break;
        }
        _speaking = true;
        _show(mr ? 'उत्तर ऐका…' : 'Speaking…');
        await SpeechService.instance.speak(id:'conversation',text:answerToSpeech(result.answer,widget.lang),lang:widget.lang);
        _speaking = false;
        // Let speaker audio settle before opening the microphone again.
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    } on TimeoutException {
      _show(mr ? 'उत्तर येण्यास वेळ लागला. पुन्हा प्रयत्न करा.' : 'The voice request timed out. Please retry.');
    } catch (error) {
      debugPrint('Voice session failed during $_status: $error');
      _show(mr ? 'आवाज प्रक्रिया पूर्ण झाली नाही. मायक्रोफोन आणि इंटरनेट तपासून पुन्हा प्रयत्न करा.' : 'Could not complete voice processing. Check microphone access and internet, then retry.');
    } finally {
      _running = false;
      _speaking = false;
      if (mounted && !_ended) setState(() {});
      if (_ended) await _recorder.dispose();
    }
  }

  void _end() {
    if (_ended) return;
    _ended = true;
    final done = _stopRecording;
    if (done != null && !done.isCompleted) done.complete();
    unawaited(VoiceInputService.instance.cancel());
    unawaited(SpeechService.instance.stop());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _ended = true;
    WidgetsBinding.instance.removeObserver(this);
    final done = _stopRecording;
    if (done != null && !done.isCompleted) done.complete();
    unawaited(VoiceInputService.instance.cancel());
    unawaited(SpeechService.instance.stop());
    // Recording's finally block owns cleanup while a turn is active.
    if (!_running) unawaited(_recorder.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(child: SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.78,
    child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [
      const AppLogo(size: 72), const SizedBox(height: 20),
      Text(_status, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
      const SizedBox(height: 16),
      if (_recording) ...[
        LinearProgressIndicator(value: _level, minHeight: 8),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () {
          _manualSubmit = true;
          final done = _stopRecording;
          if (done != null && !done.isCompleted) done.complete();
        }, icon: const Icon(Icons.send), label: Text(mr ? 'आता पाठवा' : 'Send now')),
      ],
      Expanded(child: SingleChildScrollView(child: Text(_transcript,style:const TextStyle(fontSize:18,height:1.6)))),
      if (!_running) OutlinedButton.icon(onPressed: () {
        setState(() => _running = true);
        _run();
      }, icon: const Icon(Icons.mic), label: Text(mr ? 'पुन्हा बोला' : 'Try again')),
      if (_speaking) TextButton(onPressed: () => SpeechService.instance.stop(), child: Text(mr ? 'उत्तर थांबवा आणि बोला' : 'Stop answer and speak')),
      FilledButton.icon(onPressed:_end,icon:const Icon(Icons.call_end),label:Text(mr ? 'संभाषण बंद करा' : 'End conversation')),
    ])),
  ));
}
