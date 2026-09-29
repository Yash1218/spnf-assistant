import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/lesson_video_player.dart';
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
  bool _fullscreen = false;
  bool _showFullscreenControls = false;
  bool _zoom = true;
  bool _changingFullscreen = false;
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
    if (_fullscreen) {
      SystemChrome.setPreferredOrientations([]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _controller?.removeListener(_refresh);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _setFullscreen(bool fullscreen) async {
    if (_changingFullscreen) return;
    _changingFullscreen = true;
    setState(() => _fullscreen = fullscreen);
    try {
      await SystemChrome.setPreferredOrientations(fullscreen
          ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
          : []);
      if (!mounted) return;
      await SystemChrome.setEnabledSystemUIMode(
          fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    } finally {
      _changingFullscreen = false;
    }
  }

  Widget _controls(VideoPlayerController c) => LessonVideoControls(
        controller: c,
        lang: widget.lang,
        fullscreen: _fullscreen,
        zoom: _zoom,
        onFullscreen: () => _setFullscreen(!_fullscreen),
        onZoom: () => setState(() => _zoom = !_zoom),
      );

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final lesson = widget.lesson;
    final article = lesson.articleId == null
        ? null
        : ContentService.instance.byId(lesson.articleId!, widget.lang);
    final error = _failed || (c?.value.hasError ?? false);
    if (_fullscreen && c != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _setFullscreen(false);
        },
        child: Theme(
            data: ThemeData.dark(useMaterial3: true),
            child: Scaffold(
              backgroundColor: Colors.black,
              body: SafeArea(
                  child: Stack(fit: StackFit.expand, children: [
                Semantics(
                  button: true,
                  label:
                      tr('नियंत्रणे दाखवा किंवा लपवा', 'Show or hide controls'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() =>
                        _showFullscreenControls = !_showFullscreenControls),
                    child: Center(
                        child: LessonVideoPicture(controller: c, zoom: _zoom)),
                  ),
                ),
                Positioned(
                    top: 8,
                    left: 16,
                    child: IgnorePointer(
                        child: Text(
                      tr('नियंत्रणांसाठी स्क्रीनला स्पर्श करा',
                          'Tap the screen for controls'),
                      style: const TextStyle(
                          color: Colors.white,
                          backgroundColor: Colors.black54,
                          fontSize: 14),
                    ))),
                Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton.filled(
                      tooltip: tr('लहान स्क्रीन', 'Exit fullscreen'),
                      onPressed: () => _setFullscreen(false),
                      icon: const Icon(Icons.fullscreen_exit),
                    )),
                if (_showFullscreenControls)
                  Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: ColoredBox(
                        color: Colors.black87,
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: _controls(c)),
                      )),
              ])),
            )),
      );
    }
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
          LessonVideoPicture(controller: c, zoom: _zoom),
          _controls(c),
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
