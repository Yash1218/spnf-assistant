import 'package:flutter_test/flutter_test.dart';
import 'package:spnf_assistant/services/voice_turn_detector.dart';

void main() {
  final start = DateTime(2026);
  test('quiet speech below the old threshold triggers submission after a pause', () {
    final detector = VoiceTurnDetector(start);
    detector.add(-48, start.add(const Duration(seconds: 1)));
    expect(detector.heardSpeech, isTrue);
    expect(detector.shouldSubmit(start.add(const Duration(seconds: 2))), isFalse);
    expect(detector.shouldSubmit(start.add(const Duration(milliseconds: 3300))), isTrue);
  });
  test('constant noise cannot keep a turn open forever', () {
    final detector = VoiceTurnDetector(start);
    for (var i = 0; i <= 20; i++) {
      detector.add(-30, start.add(Duration(seconds: i)));
    }
    expect(detector.shouldSubmit(start.add(const Duration(seconds: 20))), isTrue);
  });
  test('missing or invalid levels do not claim speech and still time out', () {
    final detector = VoiceTurnDetector(start);
    detector.add(double.nan, start);
    detector.add(double.negativeInfinity, start);
    expect(detector.heardSpeech, isFalse);
    expect(detector.shouldSubmit(start.add(const Duration(seconds: 20))), isTrue);
  });
}
