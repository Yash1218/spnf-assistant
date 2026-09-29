import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/video_lesson.dart';
import '../services/content_service.dart';
import 'article_screen.dart';

class VideoLessonScreen extends StatefulWidget {
  final VideoLesson lesson;
  final String lang;
  const VideoLessonScreen(
      {super.key, required this.lesson, required this.lang});
  @override
  State<VideoLessonScreen> createState() => _VideoLessonScreenState();
}

class _VideoLessonScreenState extends State<VideoLessonScreen>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _loading = true;
  String tr(String mr, String en) => widget.lang == 'mr' ? mr : en;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    final previous = _controller;
    _controller = null;
    previous?.removeListener(_refresh);
    await previous?.dispose();
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final controller = VideoPlayerController.asset(widget.lesson.asset);
    _controller = controller;
    controller.addListener(_refresh);
    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      if (!mounted || _controller != controller) return;
      setState(() => _loading = false);
    } catch (_) {
      if (mounted && _controller == controller) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _controller?.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.removeListener(_refresh);
    _controller?.dispose();
    super.dispose();
  }

  String stamp(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  Future<void> _toggle() async {
    final c = _controller!;
    if (c.value.isPlaying) {
      await c.pause();
      return;
    }
    if (c.value.position >= c.value.duration) await c.seekTo(Duration.zero);
    if (mounted) await c.play();
  }

  Future<void> _seek(int seconds) async {
    final c = _controller!;
    final target = (c.value.position.inMilliseconds + seconds * 1000)
        .clamp(0, c.value.duration.inMilliseconds);
    await c.seekTo(Duration(milliseconds: target));
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final lesson = widget.lesson;
    final article = lesson.articleId == null
        ? null
        : ContentService.instance.byId(lesson.articleId!, widget.lang);
    final error = _failed || (c?.value.hasError ?? false);
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title(widget.lang))),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
        if (error)
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    const Icon(Icons.videocam_off_outlined, size: 40),
                    const SizedBox(height: 12),
                    Text(tr('व्हिडिओ सुरू झाला नाही. पुन्हा प्रयत्न करा.',
                        'Could not open this video. Please try again.')),
                    TextButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: Text(tr('पुन्हा प्रयत्न करा', 'Retry'))),
                  ])))
        else if (_loading || c == null || !c.value.isInitialized)
          const AspectRatio(
              aspectRatio: 16 / 9,
              child: Center(child: CircularProgressIndicator()))
        else ...[
          Container(
              color: Colors.black,
              height: MediaQuery.sizeOf(context).height * .45,
              child: Center(
                  child: AspectRatio(
                      aspectRatio: c.value.aspectRatio,
                      child: VideoPlayer(c)))),
          if (c.value.isBuffering) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Semantics(
              label: tr('व्हिडिओमध्ये पुढे किंवा मागे जा', 'Seek video'),
              child: VideoProgressIndicator(c,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 16))),
          Text('${stamp(c.value.position)} / ${stamp(c.value.duration)}',
              textAlign: TextAlign.center),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                tooltip: tr('१० सेकंद मागे', 'Back 10 seconds'),
                onPressed: () => _seek(-10),
                icon: const Icon(Icons.replay_10),
                iconSize: 32),
            IconButton.filled(
                tooltip: c.value.isPlaying
                    ? tr('थांबवा', 'Pause')
                    : tr('प्ले करा', 'Play'),
                onPressed: _toggle,
                icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow),
                iconSize: 38),
            IconButton(
                tooltip: tr('१० सेकंद पुढे', 'Forward 10 seconds'),
                onPressed: () => _seek(10),
                icon: const Icon(Icons.forward_10),
                iconSize: 32),
          ]),
        ],
        const SizedBox(height: 24),
        Text(lesson.title(widget.lang),
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Text(lesson.description(widget.lang)),
        const SizedBox(height: 16),
        Text(tr(
            'तुमच्या गतीने शिका. कृती समजून घेण्यासाठी व्हिडिओ थांबवा किंवा मागे जा.',
            'Learn at your own pace. Pause or rewind to follow each step.')),
        if (article != null) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(tr('संबंधित लेख वाचा', 'Read related article')),
              onPressed: () async {
                await c?.pause();
                if (!context.mounted) return;
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        ArticleScreen(article: article, lang: widget.lang)));
              }),
        ],
      ])),
    );
  }
}
