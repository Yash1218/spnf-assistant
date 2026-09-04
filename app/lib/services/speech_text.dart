/// Converts article markdown into text that makes sense **spoken**.
///
/// This is the part that decides whether TTS is useful or unusable. Handing
/// raw markdown to a speech engine produces:
///
///   "hash hash Materials required pipe Material pipe Quantity pipe pipe
///    dash dash dash pipe Local cow dung fresh pipe 10 kg pipe"
///
/// Nobody can follow that. So this module rewrites the structure into
/// sentences: headings become spoken lines, table rows become
/// "Local cow dung: ten kilograms", steps are announced as steps, and the
/// verification/sources block is skipped entirely — a farmer listening does
/// not need to hear a citation list read out.
///
/// Deliberately kept separate from the renderer in article_screen.dart: what
/// reads well on screen and what reads well aloud are different problems.
library;

/// Units, spelled out so the engine says them properly. Marathi TTS given
/// "10 kg" tends to fall back to English or skip the unit entirely.
const _unitsMr = {
  'kg': 'किलो',
  'g': 'ग्रॅम',
  'gram': 'ग्रॅम',
  'grams': 'ग्रॅम',
  'l': 'लिटर',
  'litre': 'लिटर',
  'litres': 'लिटर',
  'liter': 'लिटर',
  'liters': 'लिटर',
};

const _unitsEn = {
  'kg': 'kilograms',
  'g': 'grams',
  'l': 'litres',
};

/// Section headings whose content should not be spoken.
///
/// Sources and the pending-verification notice are for the reader and the
/// team, not for someone listening for a recipe. The on-screen amber banner
/// already carries the warning visually, and it is also announced up front by
/// [articleToSpeech] so a listener still hears it.
const _skipHeadings = {
  'sources',
  'संदर्भ',
  'notes and regional variation',
  'टीप आणि प्रादेशिक फरक',
};

/// Strips inline markdown from a single line.
String _inline(String text) {
  return text
      // Must be replaceAllMapped, not replaceAll: Dart's replaceAll treats the
      // replacement as a literal string, so "$1" would be written out as-is
      // rather than substituting the captured group.
      .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1)!)
      .replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => m.group(1)!)
      // Leading list markers, for lines that did not come through the block
      // parser — chat answers, mainly, where the model slipped into markdown.
      .replaceAll(RegExp(r'^\s*[-*•]\s+'), '')
      .replaceAll('**', '')
      .replaceAll('*', '')
      .replaceAll('`', '')
      .replaceAll('⚠️', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Expands bare unit abbreviations so they are pronounced, not spelled.
String _expandUnits(String text, bool marathi) {
  final units = marathi ? _unitsMr : _unitsEn;
  return text.replaceAllMapped(
    RegExp(r'(\d+(?:[.,–-]\d+)?)\s*([a-zA-Z]+)\b'),
    (match) {
      final value = match.group(1)!;
      final unit = match.group(2)!.toLowerCase();
      final expanded = units[unit];
      return expanded == null ? match.group(0)! : '$value $expanded';
    },
  );
}

/// Ends a fragment with a full stop so the engine pauses between items.
String _sentence(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return '';
  return RegExp(r'[.!?।]$').hasMatch(trimmed) ? trimmed : '$trimmed.';
}

/// Converts one article body into speech-ready text.
///
/// [lang] is 'mr' or 'en' and selects unit expansion and the step wording.
String bodyToSpeech(String markdown, String lang) {
  final marathi = lang == 'mr';
  final out = <String>[];
  final tableHeader = <String>[];
  var skipping = false;
  var stepCount = 0;

  for (final raw in markdown.split('\n')) {
    final line = raw.trim();

    if (line.isEmpty) continue;

    if (line.startsWith('## ')) {
      final heading = _inline(line.substring(3));
      skipping = _skipHeadings.contains(heading.toLowerCase());
      tableHeader.clear();
      stepCount = 0;
      if (!skipping) out.add(_sentence(heading));
      continue;
    }
    if (skipping) continue;

    // Table rows.
    if (line.startsWith('|') && line.endsWith('|')) {
      final cells = line
          .substring(1, line.length - 1)
          .split('|')
          .map((c) => _inline(c))
          .toList();

      // The |---|---| separator carries no content.
      if (cells.every((c) => RegExp(r'^:?-{2,}:?$').hasMatch(c))) continue;

      if (tableHeader.isEmpty) {
        // First row is the header — remember it but do not read the column
        // names aloud; "Material, Quantity" adds nothing spoken.
        tableHeader.addAll(cells);
        continue;
      }

      // "Local cow dung: 10 kilograms."
      if (cells.length >= 2 && cells[0].isNotEmpty) {
        out.add(_sentence('${cells[0]}: ${cells.sublist(1).join(", ")}'));
      } else if (cells.isNotEmpty) {
        out.add(_sentence(cells.join(', ')));
      }
      continue;
    }
    tableHeader.clear();

    // Numbered step.
    final numbered = RegExp(r'^(\d+)\.\s+(.*)$').firstMatch(line);
    if (numbered != null) {
      stepCount++;
      final text = _inline(numbered.group(2)!);
      final label = marathi ? 'पायरी $stepCount' : 'Step $stepCount';
      out.add(_sentence('$label. $text'));
      continue;
    }

    // Bullet.
    if (line.startsWith('- ')) {
      out.add(_sentence(_inline(line.substring(2))));
      continue;
    }

    // Plain paragraph.
    final text = _inline(line);
    if (text.isNotEmpty) out.add(_sentence(text));
  }

  return _expandUnits(out.join(' '), marathi);
}

/// Full spoken form of an article: title, the unverified warning if it
/// applies, then the body.
String articleToSpeech({
  required String title,
  required String body,
  required String lang,
  required bool reviewed,
}) {
  final marathi = lang == 'mr';
  final parts = <String>[_sentence(_inline(title))];

  // A listener cannot see the amber banner, so say it.
  if (!reviewed) {
    parts.add(marathi
        ? 'सूचना. ही माहिती अद्याप तज्ज्ञांकडून तपासलेली नाही.'
        : 'Note. This information has not been expert-reviewed yet.');
  }

  parts.add(bodyToSpeech(body, lang));
  return parts.where((p) => p.isNotEmpty).join(' ');
}

/// Chat answers are already plain prose — the system prompt asks the model not
/// to use markdown, precisely because answers get spoken. This is a light
/// safety net for when it slips.
String answerToSpeech(String answer, String lang) {
  return _expandUnits(
    answer
        .split('\n')
        .map(_inline)
        .where((line) => line.isNotEmpty)
        .map(_sentence)
        .join(' '),
    lang == 'mr',
  );
}
