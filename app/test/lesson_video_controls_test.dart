import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';
import 'package:spnf_assistant/widgets/lesson_video_player.dart';

class FakeController extends VideoPlayerController {
  FakeController() : super.asset('test.mp4') {
    value = const VideoPlayerValue(
        duration: Duration(seconds: 60),
        isInitialized: true,
        size: Size(478, 850));
  }
  @override
  Future<void> play() async {
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> pause() async {
    value = value.copyWith(isPlaying: false);
  }

  @override
  Future<void> setVolume(double volume) async {
    value = value.copyWith(volume: volume);
  }

  @override
  Future<void> seekTo(Duration position) async {
    value = value.copyWith(position: position);
  }
}

void main() {
  testWidgets('video controls play, pause, mute, seek and request fullscreen',
      (tester) async {
    final c = FakeController();
    var fullscreen = false;
    var zoom = true;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: LessonVideoControls(
      controller: c,
      lang: 'en',
      fullscreen: false,
      zoom: true,
      onFullscreen: () => fullscreen = true,
      onZoom: () => zoom = false,
    ))));
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    expect(c.value.isPlaying, isTrue);
    await tester.tap(find.byTooltip('Pause'));
    expect(c.value.isPlaying, isFalse);
    await tester.tap(find.byTooltip('Mute'));
    await tester.pump();
    expect(c.value.volume, 0);
    await tester.tap(find.byTooltip('Unmute'));
    expect(c.value.volume, 1);
    await tester.tap(find.byTooltip('Forward 10 seconds'));
    expect(c.value.position, const Duration(seconds: 10));
    await tester.tap(find.byTooltip('Back 10 seconds'));
    expect(c.value.position, Duration.zero);
    await tester.tap(find.byTooltip('Fullscreen'));
    await tester.tap(find.byTooltip('Show original frame'));
    expect(fullscreen, isTrue);
    expect(zoom, isFalse);
    await c.seekTo(const Duration(seconds: 60));
    await tester.pump();
    await tester.tap(find.byTooltip('Play'));
    expect(c.value.position, Duration.zero);
    expect(tester.takeException(), isNull);
  });
}
