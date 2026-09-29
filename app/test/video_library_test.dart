import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spnf_assistant/models/video_lesson.dart';
import 'package:spnf_assistant/screens/learn_screen.dart';
import 'package:spnf_assistant/services/content_service.dart';

void main() {
  test('every lesson has bundled video, preview and a valid related article',
      () async {
    await ContentService.instance.load();
    for (final lesson in videoLessons) {
      expect(File(lesson.asset).existsSync(), isTrue);
      expect(File(lesson.thumbnail).existsSync(), isTrue);
      expect(lesson.titleMr, isNot(contains('???')));
      if (lesson.articleId != null) {
        expect(
            ContentService.instance.byId(lesson.articleId!, 'mr'), isNotNull);
      }
    }
  });

  testWidgets('Learn switches to offline videos and searches Marathi topics',
      (tester) async {
    await ContentService.instance.load();
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: LearnScreen(lang: 'en'))));
    await tester.tap(find.text('Videos'));
    await tester.pumpAndSettle();
    expect(find.text('Watch and learn'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'बीजामृत');
    await tester.pumpAndSettle();
    expect(find.text('Beejamrut · Introduction'), findsOneWidget);
    expect(find.text('Jeevamrut · Introduction'), findsNothing);
    await tester.enterText(find.byType(TextField), 'no such video');
    await tester.pumpAndSettle();
    expect(find.text('No videos found. Try another topic.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
