import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spnf_assistant/main.dart';
import 'package:spnf_assistant/services/content_service.dart';
import 'package:spnf_assistant/strings.dart';

void main() {
  // Asset loading needs the binding up before anything reads rootBundle.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContentService (offline knowledge base)', () {
    setUpAll(() async => ContentService.instance.load());

    test('loads the bundled index', () {
      expect(ContentService.instance.isLoaded, isTrue);
      expect(ContentService.instance.articleCount, greaterThan(0));
    });

    test('finds Jeevamrut from an English query', () {
      final results = ContentService.instance.search('jeevamrut', 'en');
      expect(results, isNotEmpty);
      expect(results.first.id, 'jeevamrut');
    });

    test('finds Jeevamrut from a Marathi query', () {
      final results = ContentService.instance.search('जीवामृत', 'mr');
      expect(results, isNotEmpty);
      expect(results.first.id, 'jeevamrut');
    });

    test('returns nothing for an out-of-scope query', () {
      final results = ContentService.instance.search('zzzznotathing', 'en');
      expect(results, isEmpty);
    });

    // "ghanajeevamrut" contains "jeevamrut" as a substring, and its title
    // mentions Jeevamrut. Substring scoring alone ranks the wrong one first,
    // which would hand a farmer the liquid recipe when they asked about the
    // storable solid — or vice versa.
    test('does not confuse jeevamrut with ghanajeevamrut', () {
      expect(ContentService.instance.search('jeevamrut', 'en').first.id,
          'jeevamrut');
      expect(ContentService.instance.search('ghanajeevamrut', 'en').first.id,
          'ghanajeevamrut');
    });

    test('does not confuse them in Marathi either', () {
      expect(ContentService.instance.search('जीवामृत', 'mr').first.id,
          'jeevamrut');
      expect(ContentService.instance.search('घनजीवामृत', 'mr').first.id,
          'ghanajeevamrut');
    });

    test('finds the mulching article from Marathi and English', () {
      expect(ContentService.instance.search('आच्छादन', 'mr').first.id,
          'acchadana');
      expect(ContentService.instance.search('mulching', 'en').first.id,
          'acchadana');
    });

    test('groups articles by topic for the Learn tab', () {
      final grouped = ContentService.instance.byTopic('mr');
      expect(grouped.keys, contains('natural-inputs'));
    });

    test('byId falls back to the other language rather than returning null', () {
      final article = ContentService.instance.byId('jeevamrut', 'mr');
      expect(article, isNotNull);
      expect(article!.id, 'jeevamrut');
    });
  });

  group('Strings', () {
    test('Marathi and English both resolve', () {
      expect(const S('mr').askTab, 'विचारा');
      expect(const S('en').askTab, 'Ask');
    });

    test('every sample question is non-empty in both languages', () {
      for (final lang in ['mr', 'en']) {
        final samples = S(lang).samples;
        expect(samples, isNotEmpty);
        expect(samples.every((s) => s.trim().isNotEmpty), isTrue);
      }
    });

    // Voice strings are spoken aloud, not just displayed, so an empty or
    // untranslated one is heard as silence by exactly the users who depend
    // on it most.
    test('voice strings are present and translated in both languages', () {
      const mr = S('mr');
      const en = S('en');

      final pairs = <String, List<String>>{
        'speakNow': [mr.speakNow, en.speakNow],
        'voiceMode': [mr.voiceMode, en.voiceMode],
        'didNotCatch': [mr.didNotCatch, en.didNotCatch],
        'micDenied': [mr.micDenied, en.micDenied],
        'sttUnavailable': [mr.sttUnavailable, en.sttUnavailable],
        'sttLanguageMissing': [mr.sttLanguageMissing, en.sttLanguageMissing],
        'voiceNeedsInternet': [mr.voiceNeedsInternet, en.voiceNeedsInternet],
      };

      pairs.forEach((name, values) {
        expect(values[0].trim(), isNotEmpty, reason: '$name missing in Marathi');
        expect(values[1].trim(), isNotEmpty, reason: '$name missing in English');
        expect(values[0], isNot(values[1]),
            reason: '$name is identical in both languages - untranslated?');
      });
    });

    test('youAsked wraps the question in both languages', () {
      expect(const S('mr').youAsked('जीवामृत'), contains('जीवामृत'));
      expect(const S('en').youAsked('Jeevamrut'), contains('Jeevamrut'));
      expect(const S('mr').youAsked('x'), isNot(contains('You asked')));
    });
  });

  testWidgets('app boots to the Ask tab with sample questions shown',
      (tester) async {
    await tester.pumpWidget(const SpnfApp(initialLang: 'mr'));
    await tester.pumpAndSettle();

    // AI-first: the assistant is what you land on, per Concept §5.
    expect(find.text('विचारा'), findsWidgets);
    expect(find.text('जीवामृत म्हणजे काय?'), findsOneWidget);
  });

  testWidgets('switching to the Learn tab shows bundled articles',
      (tester) async {
    await tester.pumpWidget(const SpnfApp(initialLang: 'en'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();

    expect(find.text('What is Subhash Palekar Natural Farming?'),
        findsOneWidget);
    // Seed content is unverified — that must be visible, not hidden.
    expect(find.text('unverified'), findsWidgets);
  });
}
