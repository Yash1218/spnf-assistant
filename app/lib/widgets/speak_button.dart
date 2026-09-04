import 'package:flutter/material.dart';
import '../services/speech_service.dart';
import '../strings.dart';
import '../theme.dart';

/// Play/stop control for text-to-speech.
///
/// Rebuilds from SpeechService so that starting playback anywhere resets every
/// other button — only one thing speaks at a time, and the UI has to show that
/// honestly.
class SpeakButton extends StatelessWidget {
  /// Unique per utterance, so this button knows whether *it* is the one
  /// currently playing.
  final String id;

  /// Already converted for speech — see services/speech_text.dart.
  final String text;
  final String lang;

  /// Compact form for chat bubbles; the full labelled button for articles.
  final bool compact;

  const SpeakButton({
    super.key,
    required this.id,
    required this.text,
    required this.lang,
    this.compact = false,
  });

  Future<void> _toggle(BuildContext context) async {
    final speech = SpeechService.instance;
    final s = S(lang);

    if (speech.speakingId == id) {
      await speech.stop();
      return;
    }

    final status = await speech.statusFor(lang);
    if (!context.mounted) return;

    // Tell the user once why Marathi is not being used, rather than silently
    // reading Marathi text in an English voice and leaving them confused.
    if (status != VoiceStatus.ready && lang == 'mr') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == VoiceStatus.needsDownload
                ? s.voiceNeedsDownload
                : s.voiceUnavailable,
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }

    await speech.speak(id: id, text: text, lang: lang);
  }

  @override
  Widget build(BuildContext context) {
    final s = S(lang);

    return ListenableBuilder(
      listenable: SpeechService.instance,
      builder: (context, _) {
        final playing = SpeechService.instance.speakingId == id;

        if (compact) {
          return TextButton.icon(
            onPressed: () => _toggle(context),
            icon: Icon(playing ? Icons.stop_circle : Icons.volume_up, size: 20),
            label: Text(playing ? s.stopListening : s.listen),
            style: TextButton.styleFrom(
              foregroundColor: playing ? AppTheme.warn : AppTheme.seed,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
          );
        }

        return FilledButton.icon(
          onPressed: () => _toggle(context),
          icon: Icon(playing ? Icons.stop : Icons.volume_up, size: 22),
          label: Text(playing ? s.stopListening : s.listen),
          style: FilledButton.styleFrom(
            backgroundColor: playing ? AppTheme.warn : AppTheme.seed,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        );
      },
    );
  }
}
