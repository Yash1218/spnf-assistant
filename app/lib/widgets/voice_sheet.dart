import 'package:flutter/material.dart';
import '../services/whisper_voice_input_service.dart';
import '../strings.dart';
import '../theme.dart';

/// Full-screen listening sheet for hands-free voice mode.
///
/// Built for someone who cannot read: one enormous target, a mic level ring
/// that visibly responds to their voice, and no text they are required to
/// understand. The partial transcript is shown for people who can read, but
/// nothing depends on reading it.
///
/// Returns the recognised text, or null if nothing was heard or the user
/// backed out.
class VoiceSheet extends StatefulWidget {
  final String lang;
  const VoiceSheet({super.key, required this.lang});

  static Future<String?> show(BuildContext context, String lang) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VoiceSheet(lang: lang),
    );
  }

  @override
  State<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<VoiceSheet> {
  final _voice = WhisperVoiceInputService.instance;
  bool _startedListening = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    // Start listening as soon as the sheet appears: the user already tapped
    // the mic to get here, so making them tap again is one barrier too many.
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  Future<void> _begin() async {
    if (_startedListening) return;
    _startedListening = true;

    final text = await _voice.listen();
    // Stop can dismiss this sheet while the native recognizer is still
    // unwinding. In that case this async continuation must not pop again: a
    // second Navigator.pop() would pop the underlying chat screen and leave a
    // black app view.
    if (!mounted || _dismissed) return;
    _dismissed = true;
    Navigator.of(context).pop(text);
  }

  Future<void> _stopAndSubmit() async {
    if (_dismissed) return;
    // Stopping is a submit action, not a discard action. Native recognition
    // often keeps the final words only in its partial transcript until stop()
    // is called; listen() then returns that text and _begin() closes the sheet
    // exactly once. This is particularly important when Marathi is being
    // transcribed in Roman letters by a device recognizer.
    await _voice.stop();
  }

  @override
  void dispose() {
    _voice.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);

    return Container(
      height: MediaQuery.of(context).size.height * 0.62,
      decoration: const BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: ListenableBuilder(
        listenable: _voice,
        builder: (context, _) {
          final partial = _voice.partialTranscript;

          return Column(
            children: [
              const SizedBox(height: 14),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Spacer(),

              // Mic with a ring that grows with the input level. This is the
              // only signal a non-reader has that the phone is hearing them.
              SizedBox(
                width: 200,
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: 120 + (_voice.level * 80),
                      height: 120 + (_voice.level * 80),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.seed.withValues(alpha: 0.16),
                      ),
                    ),
                    Container(
                      width: 112,
                      height: 112,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.seed,
                      ),
                      child:
                          const Icon(Icons.mic, size: 56, color: Colors.white),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),
              Text(
                s.speakNow,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),

              // Live transcript. Useful to readers, ignorable by everyone else.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: SizedBox(
                  height: 74,
                  child: Text(
                    partial,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 17, color: AppTheme.muted, height: 1.4),
                  ),
                ),
              ),

              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: TextButton.icon(
                  onPressed: () {
                    _stopAndSubmit();
                  },
                  icon: const Icon(Icons.close, size: 20),
                  label: Text(s.stopListening),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.muted,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    textStyle: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
