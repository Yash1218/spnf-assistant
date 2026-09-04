import 'package:flutter/material.dart';
import '../models/article.dart';
import '../services/speech_service.dart';
import '../services/speech_text.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/speak_button.dart';

/// Renders one article.
///
/// The markdown is rendered by hand rather than with a package. The articles
/// use a fixed, known subset — `##` headings, bullets, numbered steps, simple
/// tables, `**bold**` — so a small renderer covers all of it, avoids a
/// dependency, and keeps full control of Devanagari line height and text size,
/// which is the thing most likely to go wrong for these users.
///
/// If articles ever need images, links, or nested lists, switch to a package
/// rather than growing this.
class ArticleScreen extends StatefulWidget {
  final Article article;
  final String lang;

  const ArticleScreen({super.key, required this.article, required this.lang});

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  Article get article => widget.article;
  String get lang => widget.lang;

  @override
  void dispose() {
    // Stop playback when leaving: audio continuing after the screen is gone
    // leaves the user with no visible way to stop it.
    SpeechService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(lang);

    return Scaffold(
      appBar: AppBar(title: Text(article.title, style: const TextStyle(fontSize: 17))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
        children: [
          if (!article.reviewed)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.warnBg,
                border: Border.all(color: AppTheme.warn),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.warning_amber, color: AppTheme.warn, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.unreviewedWarning,
                    style: const TextStyle(
                        color: AppTheme.warn, height: 1.45, fontSize: 14),
                  ),
                ),
              ]),
            ),
          Text(
            article.title,
            style: const TextStyle(
                fontSize: 24, fontWeight: FontWeight.w700, height: 1.3),
          ),
          const SizedBox(height: 16),
          // Placed directly under the title, before the content: a user who
          // cannot read needs this to be the first thing they can act on,
          // not something found after scrolling past text they can't read.
          Align(
            alignment: Alignment.centerLeft,
            child: SpeakButton(
              id: 'article:${article.id}.${article.lang}',
              lang: lang,
              text: articleToSpeech(
                title: article.title,
                body: article.body,
                lang: article.lang,
                reviewed: article.reviewed,
              ),
            ),
          ),
          const SizedBox(height: 24),
          ..._render(article.body),
        ],
      ),
    );
  }

  List<Widget> _render(String markdown) {
    final widgets = <Widget>[];
    final lines = markdown.split('\n');
    final paragraph = <String>[];
    final tableRows = <List<String>>[];

    void flushParagraph() {
      if (paragraph.isEmpty) return;
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: _rich(paragraph.join(' '), const TextStyle(height: 1.65, fontSize: 16)),
      ));
      paragraph.clear();
    }

    void flushTable() {
      if (tableRows.isEmpty) return;
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppTheme.line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              for (var r = 0; r < tableRows.length; r++)
                Container(
                  decoration: BoxDecoration(
                    color: r == 0 ? AppTheme.surface : null,
                    border: r < tableRows.length - 1
                        ? const Border(bottom: BorderSide(color: AppTheme.line))
                        : null,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final cell in tableRows[r])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            child: _rich(
                              cell,
                              TextStyle(
                                fontSize: 15,
                                height: 1.4,
                                fontWeight:
                                    r == 0 ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ));
      tableRows.clear();
    }

    for (final raw in lines) {
      final line = raw.trimRight();
      final trimmed = line.trim();

      // Table rows. The |---|---| separator carries no content.
      if (trimmed.startsWith('|') && trimmed.endsWith('|')) {
        flushParagraph();
        final cells = trimmed
            .substring(1, trimmed.length - 1)
            .split('|')
            .map((c) => c.trim())
            .toList();
        if (cells.every((c) => RegExp(r'^:?-{2,}:?$').hasMatch(c))) continue;
        tableRows.add(cells);
        continue;
      }
      flushTable();

      if (trimmed.isEmpty) {
        flushParagraph();
        continue;
      }

      if (trimmed.startsWith('## ')) {
        flushParagraph();
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 12),
          child: Text(
            trimmed.substring(3),
            style: const TextStyle(
                fontSize: 19, fontWeight: FontWeight.w700, height: 1.35),
          ),
        ));
        continue;
      }

      // Bullet
      if (trimmed.startsWith('- ')) {
        flushParagraph();
        widgets.add(_listItem('•', trimmed.substring(2)));
        continue;
      }

      // Numbered step
      final numbered = RegExp(r'^(\d+)\.\s+(.*)$').firstMatch(trimmed);
      if (numbered != null) {
        flushParagraph();
        widgets.add(_listItem('${numbered.group(1)}.', numbered.group(2)!));
        continue;
      }

      paragraph.add(trimmed);
    }

    flushParagraph();
    flushTable();
    return widgets;
  }

  Widget _listItem(String marker, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 26,
              child: Text(
                marker,
                style: const TextStyle(
                    fontSize: 16, height: 1.6, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: _rich(text, const TextStyle(fontSize: 16, height: 1.6)),
            ),
          ],
        ),
      );

  /// Handles **bold** spans inside a line.
  Widget _rich(String text, TextStyle base) {
    final spans = <TextSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*');
    var cursor = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(TextSpan(
        text: match.group(1),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ));
      cursor = match.end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));

    return SelectableText.rich(TextSpan(style: base, children: spans));
  }
}
