import 'dart:async';

import 'package:flutter/material.dart';
import '../models/article.dart';
import '../services/api_service.dart';
import '../services/content_service.dart';
import '../services/speech_service.dart';
import '../services/speech_text.dart';
import '../services/whisper_voice_input_service.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/speak_button.dart';
import '../widgets/voice_sheet.dart';
import '../widgets/crop_query_sheet.dart';
import 'article_screen.dart';

/// The AI assistant — the core of the product.
class ChatScreen extends StatefulWidget {
  final String lang;
  final bool online;
  final VoidCallback onRetryConnection;
  final VoidCallback onGoToLearn;

  const ChatScreen({
    super.key,
    required this.lang,
    required this.online,
    required this.onRetryConnection,
    required this.onGoToLearn,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <ChatMessage>[];
  bool _busy = false;

  @override
  void dispose() {
    SpeechService.instance.stop();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// [spoken] marks a question that arrived by voice. It changes two things:
  /// the transcription is read back before answering, and the answer is
  /// spoken automatically. A typed question gets neither — someone who typed
  /// can read.
  Future<void> _send(String question, {bool spoken = false}) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _busy) return;

    final s = S(widget.lang);

    setState(() {
      _messages.add(ChatMessage(text: trimmed, fromUser: true));
      _busy = true;
    });
    _controller.clear();
    _scrollToEnd();

    // Read the transcription back. Deliberately not awaited: the answer is
    // fetched while this plays, so confirmation costs no extra waiting. A
    // mis-hearing is audible, and the user can just ask again.
    if (spoken) {
      SpeechService.instance.speak(
        id: 'echo:${_messages.length}',
        text: s.youAsked(trimmed),
        lang: widget.lang,
      );
    }

    final result = await ApiService.instance.ask(
      trimmed,
      source: spoken ? 'voice' : 'text',
    );
    if (!mounted) return;

    final answerText =
        result.answer == '__OFFLINE__' ? s.offlineChatBody : result.answer;
    final answerIndex = _messages.length;

    setState(() {
      _messages.add(ChatMessage(
        text: answerText,
        fromUser: false,
        sources: result.sources,
        isError: result.isError,
        cached: result.cached,
      ));
      _busy = false;
    });
    _scrollToEnd();

    // Close the loop: asked by voice, answered by voice.
    if (spoken && !result.isError) {
      await SpeechService.instance.speak(
        id: 'answer:$answerIndex',
        text: answerToSpeech(answerText, widget.lang),
        lang: widget.lang,
      );
    }
  }

  /// Runs the voice flow: check what is blocking, warn if needed, listen,
  /// then send whatever was heard.
  Future<void> _askByVoice() async {
    if (_busy) return;
    final s = S(widget.lang);
    final messenger = ScaffoldMessenger.of(context);

    // Voice input is cloud-backed, so it cannot work offline. Say so rather
    // than opening a mic that will never hear anything.
    if (!widget.online) {
      messenger.showSnackBar(SnackBar(content: Text(s.voiceNeedsInternet)));
      return;
    }

    // Anything already speaking must stop before the mic opens, or the phone
    // records its own voice.
    await SpeechService.instance.stop();

    if (!await WhisperVoiceInputService.instance.hasPermission()) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(s.micDenied)));
      }
      return;
    }
    if (!mounted) return;

    /* Legacy native recognizer gate (replaced by backend Whisper).
    switch (blocker) {
      case VoiceInputBlocker.noPermission:
        messenger.showSnackBar(SnackBar(content: Text(s.micDenied)));
        return;
      case VoiceInputBlocker.unavailable:
        messenger.showSnackBar(SnackBar(content: Text(s.sttUnavailable)));
        return;
      case VoiceInputBlocker.languageMissing:
        // Not fatal — recognition falls back to English. Warn and continue.
        messenger.showSnackBar(
          SnackBar(content: Text(s.sttLanguageMissing)),
        );
      case VoiceInputBlocker.none:
        break;
    }

    */
    final heard = await VoiceSheet.show(context, widget.lang);
    if (!mounted) return;

    if (heard == null || heard.trim().isEmpty) {
      // Speak the failure too — a non-reader would otherwise get silence and
      // no idea whether the app heard them.
      SpeechService.instance.speak(
        id: 'nothing-heard',
        text: s.didNotCatch,
        lang: widget.lang,
      );
      messenger.showSnackBar(SnackBar(content: Text(s.didNotCatch)));
      return;
    }

    await _send(heard, spoken: true);
  }

  Future<void> _startCropQuery() async {
    if (_busy || !widget.online) return;
    final question = await CropQuerySheet.show(context, widget.lang);
    if (question != null && mounted) await _send(question);
  }

  void _scrollToEnd() {
    // Wait a frame so the new message is laid out before scrolling to it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _clear() {
    // Clearing the conversation must also stop anything being read from it.
    SpeechService.instance.stop();
    ApiService.instance.clearHistory();
    setState(_messages.clear);
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);

    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? _Welcome(
                  lang: widget.lang,
                  onPick: _send,
                  onVoice: widget.online ? _askByVoice : null,
                  onCropQuery: widget.online ? _startCropQuery : null,
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: _messages.length + (_busy ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= _messages.length) {
                      return _Thinking(lang: widget.lang);
                    }
                    return _Bubble(
                      message: _messages[i],
                      index: i,
                      lang: widget.lang,
                      onSourceTap: (ref) => _openArticle(ref),
                    );
                  },
                ),
        ),
        if (_messages.isNotEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: _busy ? null : _clear,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(s.clearChat),
              ),
            ),
          ),
        _Composer(
          controller: _controller,
          lang: widget.lang,
          enabled: widget.online && !_busy,
          online: widget.online,
          onSend: _send,
          onVoice: _askByVoice,
          onCropQuery: _startCropQuery,
          onRetry: widget.onRetryConnection,
          onGoToLearn: widget.onGoToLearn,
        ),
      ],
    );
  }

  void _openArticle(ArticleRef ref) {
    final article = ContentService.instance.byId(ref.id, widget.lang);
    if (article == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ArticleScreen(article: article, lang: widget.lang),
    ));
  }
}

class _Welcome extends StatelessWidget {
  final String lang;
  final ValueChanged<String> onPick;
  final VoidCallback? onVoice;
  final VoidCallback? onCropQuery;
  const _Welcome({
    required this.lang,
    required this.onPick,
    this.onVoice,
    this.onCropQuery,
  });

  @override
  Widget build(BuildContext context) {
    final s = S(lang);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.eco, size: 56, color: AppTheme.seed),
          const SizedBox(height: 20),
          Text(
            s.welcomeTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            s.welcomeBody,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, height: 1.5),
          ),
          const SizedBox(height: 24),

          if (onCropQuery != null) ...[
            FilledButton.icon(
              onPressed: onCropQuery,
              icon: const Icon(Icons.agriculture),
              label: Text(s.cropHelp),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // The primary action on an empty screen, above the sample questions:
          // a user who cannot read the samples can still start here.
          if (onVoice != null) ...[
            FilledButton.icon(
              onPressed: onVoice,
              icon: const Icon(Icons.mic, size: 26),
              label: Text(s.voiceMode),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.seed,
                padding: const EdgeInsets.symmetric(vertical: 18),
                textStyle:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 24),
          ],
          // Sample questions do real work here: many users will not know what
          // this thing can be asked. Tapping one is the fastest way to find out.
          for (final sample in s.samples)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton(
                onPressed: () => onPick(sample),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  side: const BorderSide(color: AppTheme.line),
                  foregroundColor: AppTheme.ink,
                  backgroundColor: AppTheme.card,
                ),
                child: Text(sample, textAlign: TextAlign.start),
              ),
            ),
        ],
      ),
    );
  }
}

/// Waiting indicator.
///
/// Free-tier latency has been measured anywhere from 2 to 59 seconds for the
/// same request, so a bare spinner can sit there for a minute looking broken.
/// After a few seconds this says so explicitly — a user who thinks the app has
/// frozen will close it, while one who knows it is still working will wait.
class _Thinking extends StatefulWidget {
  final String lang;
  const _Thinking({required this.lang});

  @override
  State<_Thinking> createState() => _ThinkingState();
}

class _ThinkingState extends State<_Thinking> {
  late final Stopwatch _watch = Stopwatch()..start();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);
    final slow = _watch.elapsed > ApiService.slowThreshold;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.thinking, style: const TextStyle(color: AppTheme.muted)),
                if (slow) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${s.stillWorking} (${_watch.elapsed.inSeconds}s)',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final int index;
  final String lang;
  final ValueChanged<ArticleRef>? onSourceTap;

  const _Bubble({
    required this.message,
    required this.index,
    required this.lang,
    this.onSourceTap,
  });

  @override
  Widget build(BuildContext context) {
    final m = message;
    final s = S(lang);

    if (m.fromUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.82,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppTheme.seed,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Text(m.text,
                style: const TextStyle(color: Colors.white, height: 1.45)),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: m.isError ? AppTheme.warnBg : AppTheme.card,
              border:
                  Border.all(color: m.isError ? AppTheme.warn : AppTheme.line),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: SelectableText(
              m.text,
              style: TextStyle(
                height: 1.55,
                color: m.isError ? AppTheme.warn : AppTheme.ink,
              ),
            ),
          ),
          // Listen control on every real answer. A user who cannot read needs
          // the answer spoken as much as the articles — TTS on articles alone
          // would only half-solve their problem.
          if (!m.isError)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SpeakButton(
                  id: 'answer:$index',
                  lang: lang,
                  text: answerToSpeech(m.text, lang),
                  compact: true,
                ),
              ),
            ),
          if (m.sources.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final source in m.sources)
                  ActionChip(
                    onPressed: () => onSourceTap?.call(source),
                    avatar: Icon(
                      source.reviewed
                          ? Icons.article_outlined
                          : Icons.warning_amber,
                      size: 16,
                      color: source.reviewed ? AppTheme.seed : AppTheme.warn,
                    ),
                    label: Text(
                      source.reviewed
                          ? source.title
                          : '${source.title} · ${s.unreviewed}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    backgroundColor:
                        source.reviewed ? AppTheme.card : AppTheme.warnBg,
                    side: BorderSide(
                      color: source.reviewed ? AppTheme.line : AppTheme.warn,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final String lang;
  final bool enabled;
  final bool online;
  final ValueChanged<String> onSend;
  final VoidCallback onVoice;
  final VoidCallback onCropQuery;
  final VoidCallback onRetry;
  final VoidCallback onGoToLearn;

  const _Composer({
    required this.controller,
    required this.lang,
    required this.enabled,
    required this.online,
    required this.onSend,
    required this.onVoice,
    required this.onCropQuery,
    required this.onRetry,
    required this.onGoToLearn,
  });

  @override
  Widget build(BuildContext context) {
    final s = S(lang);

    // Offline: replace the input entirely rather than showing a disabled box
    // the user will tap at repeatedly. Say why, and offer what still works.
    if (!online) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        decoration: const BoxDecoration(
          color: AppTheme.card,
          border: Border(top: BorderSide(color: AppTheme.line)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.offlineChatBody,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.muted, height: 1.5),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(s.retry),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onGoToLearn,
                  icon: const Icon(Icons.menu_book, size: 18),
                  label: Text(s.goToLearn),
                ),
              ),
            ]),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
      decoration: const BoxDecoration(
        color: AppTheme.card,
        border: Border(top: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            height: 52,
            width: 44,
            child: IconButton(
              onPressed: enabled ? onCropQuery : null,
              tooltip: s.cropHelp,
              icon: const Icon(Icons.agriculture_outlined, size: 24),
              color: AppTheme.seed,
            ),
          ),
          // Mic sits before the text field: for a user who cannot read, it is
          // the primary input, not an accessory to typing.
          SizedBox(
            height: 52,
            width: 52,
            child: IconButton(
              onPressed: enabled ? onVoice : null,
              tooltip: s.tapToSpeak,
              icon: const Icon(Icons.mic, size: 26),
              style: IconButton.styleFrom(
                foregroundColor: AppTheme.seed,
                backgroundColor: AppTheme.seed.withValues(alpha: 0.10),
                shape: const CircleBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: onSend,
              decoration: InputDecoration(hintText: s.askHint),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 52,
            width: 52,
            child: FilledButton(
              onPressed: enabled ? () => onSend(controller.text) : null,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
              ),
              child: const Icon(Icons.arrow_upward, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}
