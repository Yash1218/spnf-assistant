/// Conservative pause detection; the UI also offers explicit submission.
class VoiceTurnDetector {
  VoiceTurnDetector(this.started);
  final DateTime started;
  DateTime? _lastSpeech;
  bool get heardSpeech => _lastSpeech != null;

  void add(double decibels, DateTime now) {
    if (decibels.isFinite && decibels > -55) _lastSpeech = now;
  }

  bool shouldSubmit(DateTime now) =>
      (_lastSpeech != null && now.difference(_lastSpeech!).inMilliseconds >= 2200) ||
      now.difference(started).inSeconds >= 20;
}
