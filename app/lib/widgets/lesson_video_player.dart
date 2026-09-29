import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// The supplied clips have a centred landscape picture inside a portrait frame.
/// Zoom removes only that letterboxing; original-frame mode remains available.
class LessonVideoPicture extends StatelessWidget {
  final VideoPlayerController controller;
  final bool zoom;
  const LessonVideoPicture(
      {super.key, required this.controller, required this.zoom});

  @override
  Widget build(BuildContext context) {
    final size = controller.value.size;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRect(
          child: ColoredBox(
              color: Colors.black,
              child: FittedBox(
                fit: zoom ? BoxFit.cover : BoxFit.contain,
                child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: VideoPlayer(controller)),
              ))),
    );
  }
}

class LessonVideoControls extends StatelessWidget {
  final VideoPlayerController controller;
  final String lang;
  final bool fullscreen, zoom;
  final VoidCallback onFullscreen, onZoom;
  const LessonVideoControls(
      {super.key,
      required this.controller,
      required this.lang,
      required this.fullscreen,
      required this.zoom,
      required this.onFullscreen,
      required this.onZoom});
  String tr(String mr, String en) => lang == 'mr' ? mr : en;
  String stamp(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  Future<void> toggle() async {
    if (controller.value.isPlaying) {
      await controller.pause();
      return;
    }
    if (controller.value.position >= controller.value.duration) {
      await controller.seekTo(Duration.zero);
    }
    await controller.play();
  }

  Future<void> seek(int seconds) => controller.seekTo(Duration(
      milliseconds: (controller.value.position.inMilliseconds + seconds * 1000)
          .clamp(0, controller.value.duration.inMilliseconds)));

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: controller,
        builder: (context, value, _) =>
            Column(mainAxisSize: MainAxisSize.min, children: [
          if (value.isBuffering) const LinearProgressIndicator(),
          Semantics(
              label: tr('व्हिडिओमध्ये पुढे किंवा मागे जा', 'Seek video'),
              child: VideoProgressIndicator(controller,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 12))),
          Text('${stamp(value.position)} / ${stamp(value.duration)}',
              style: const TextStyle(fontSize: 14)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            IconButton(
                tooltip: tr('१० सेकंद मागे', 'Back 10 seconds'),
                onPressed: () => seek(-10),
                icon: const Icon(Icons.replay_10)),
            IconButton.filled(
                tooltip: value.isPlaying
                    ? tr('थांबवा', 'Pause')
                    : tr('प्ले करा', 'Play'),
                onPressed: toggle,
                icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                iconSize: 36),
            IconButton(
                tooltip: tr('१० सेकंद पुढे', 'Forward 10 seconds'),
                onPressed: () => seek(10),
                icon: const Icon(Icons.forward_10)),
            IconButton(
                tooltip: zoom
                    ? tr('मूळ आकार', 'Show original frame')
                    : tr('चित्र मोठे करा', 'Enlarge picture'),
                onPressed: onZoom,
                icon: Icon(zoom ? Icons.fit_screen : Icons.zoom_in)),
            IconButton(
                tooltip: fullscreen
                    ? tr('लहान स्क्रीन', 'Exit fullscreen')
                    : tr('पूर्ण स्क्रीन', 'Fullscreen'),
                onPressed: onFullscreen,
                icon: Icon(
                    fullscreen ? Icons.fullscreen_exit : Icons.fullscreen)),
          ]),
          Row(children: [
            IconButton(
                tooltip: value.volume == 0
                    ? tr('आवाज सुरू करा', 'Unmute')
                    : tr('आवाज बंद करा', 'Mute'),
                onPressed: () =>
                    controller.setVolume(value.volume == 0 ? 1 : 0),
                icon: Icon(
                    value.volume == 0 ? Icons.volume_off : Icons.volume_up)),
            Expanded(
                child: Slider(
                    value: value.volume.clamp(0.0, 1.0),
                    onChanged: controller.setVolume,
                    semanticFormatterCallback: (v) =>
                        '${tr('आवाज', 'Volume')} ${(v * 100).round()}%')),
            SizedBox(
                width: 44,
                child: Text('${(value.volume * 100).round()}%',
                    style: const TextStyle(fontSize: 14))),
          ]),
        ]),
      );
}
