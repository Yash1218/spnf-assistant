import 'package:flutter_test/flutter_test.dart';
import 'package:spnf_assistant/services/speech_text.dart';

/// The speech extractor decides whether TTS is useful or unlistenable, so it
/// is tested directly rather than only through the UI. Every case here is a
/// thing that, unhandled, gets read aloud as literal punctuation.
void main() {
  group('bodyToSpeech', () {
    test('drops heading markers but keeps the heading text', () {
      final out = bodyToSpeech('## Materials required\nSome text.', 'en');
      expect(out, contains('Materials required'));
      expect(out, isNot(contains('#')));
    });

    test('turns table rows into sentences, not pipes', () {
      const md = '''
| Material | Quantity |
|---|---|
| Local cow dung | 10 kg |
| Cow urine | 5 litres |
''';
      final out = bodyToSpeech(md, 'en');
      expect(out, contains('Local cow dung: 10 kilograms'));
      expect(out, contains('Cow urine: 5 litres'));
      expect(out, isNot(contains('|')));
      expect(out, isNot(contains('---')));
    });

    test('does not read the table header row as content', () {
      const md = '''
| Material | Quantity |
|---|---|
| Jaggery | 2 kg |
''';
      final out = bodyToSpeech(md, 'en');
      // "Material, Quantity" spoken aloud adds nothing.
      expect(out, isNot(contains('Material: Quantity')));
      expect(out, contains('Jaggery'));
    });

    test('announces numbered steps', () {
      const md = '1. Fill the drum.\n2. Add the dung.';
      final out = bodyToSpeech(md, 'en');
      expect(out, contains('Step 1'));
      expect(out, contains('Step 2'));
    });

    test('announces steps in Marathi', () {
      const md = '1. ड्रममध्ये पाणी घ्या.\n2. शेण टाका.';
      final out = bodyToSpeech(md, 'mr');
      expect(out, contains('पायरी 1'));
      expect(out, contains('पायरी 2'));
    });

    test('strips bold markers', () {
      final out = bodyToSpeech('This is **very** important.', 'en');
      expect(out, contains('very'));
      expect(out, isNot(contains('*')));
    });

    test('skips the sources section', () {
      const md = '''
## Summary
Useful text.

## Sources
PENDING VERIFICATION. Prototype content, not checked.
''';
      final out = bodyToSpeech(md, 'en');
      expect(out, contains('Useful text'));
      expect(out, isNot(contains('PENDING')));
    });

    test('skips the Marathi sources section', () {
      const md = '''
## थोडक्यात
उपयुक्त माहिती.

## संदर्भ
पडताळणी बाकी आहे.
''';
      final out = bodyToSpeech(md, 'mr');
      expect(out, contains('उपयुक्त माहिती'));
      expect(out, isNot(contains('पडताळणी')));
    });

    test('expands units in Marathi', () {
      final out = bodyToSpeech('- 10 kg शेण', 'mr');
      expect(out, contains('किलो'));
      expect(out, isNot(contains('kg')));
    });

    test('adds sentence breaks so the engine pauses between bullets', () {
      final out = bodyToSpeech('- First item\n- Second item', 'en');
      expect(out, contains('First item. Second item'));
    });

    test('produces no markdown punctuation at all', () {
      const md = '''
## Heading
Some **bold** text.
- A bullet
1. A step
| A | B |
|---|---|
| c | d |
''';
      final out = bodyToSpeech(md, 'en');
      for (final ch in ['#', '*', '|', '`']) {
        expect(out, isNot(contains(ch)), reason: 'leaked "$ch" into speech');
      }
    });
  });

  group('articleToSpeech', () {
    test('announces the unverified warning, since it cannot be seen', () {
      final out = articleToSpeech(
        title: 'Jeevamrut',
        body: '## Summary\nText.',
        lang: 'en',
        reviewed: false,
      );
      expect(out, contains('not been expert-reviewed'));
    });

    test('omits the warning for reviewed articles', () {
      final out = articleToSpeech(
        title: 'Jeevamrut',
        body: '## Summary\nText.',
        lang: 'en',
        reviewed: true,
      );
      expect(out, isNot(contains('expert-reviewed')));
    });

    test('leads with the title', () {
      final out = articleToSpeech(
        title: 'Preparing Jeevamrut',
        body: 'Text.',
        lang: 'en',
        reviewed: true,
      );
      expect(out.startsWith('Preparing Jeevamrut.'), isTrue);
    });
  });

  group('answerToSpeech', () {
    test('cleans markdown the model may have slipped in', () {
      final out = answerToSpeech('Use **10 kg** of dung.\n\n- Mix well', 'en');
      expect(out, isNot(contains('*')));
      expect(out, contains('kilograms'));
    });

    test('handles an empty answer without throwing', () {
      expect(answerToSpeech('', 'mr'), isEmpty);
    });
  });
}
