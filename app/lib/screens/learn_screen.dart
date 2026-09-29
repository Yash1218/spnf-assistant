import 'package:flutter/material.dart';
import '../models/article.dart';
import '../services/content_service.dart';
import '../strings.dart';
import '../theme.dart';
import 'article_screen.dart';
import 'video_library.dart';

/// Browse and search the knowledge base. Works entirely offline — every
/// article shown here is bundled inside the APK.
class LearnScreen extends StatefulWidget {
  final String lang;
  const LearnScreen({super.key, required this.lang});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  final _controller = TextEditingController();
  String _query = '';
  bool _videos = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);
    final content = ContentService.instance;
    final searching = _query.trim().isNotEmpty;
    final results =
        searching ? content.search(_query, widget.lang) : const <Article>[];
    final grouped = content.byTopic(widget.lang);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.article_outlined),
                      label: Text(widget.lang == 'mr' ? 'लेख' : 'Articles')),
                  ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.ondemand_video),
                      label: Text(widget.lang == 'mr' ? 'व्हिडिओ' : 'Videos')),
                ],
                selected: {_videos},
                onSelectionChanged: (value) =>
                    setState(() => _videos = value.first),
              )),
        ),
        if (content.allowDrafts)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(s.draftPreview,
                style: const TextStyle(color: AppTheme.warn)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _controller,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: _videos
                  ? (widget.lang == 'mr'
                      ? 'व्हिडिओ शोधा...'
                      : 'Search videos...')
                  : s.searchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searching
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: _videos
              ? VideoLibrary(lang: widget.lang, query: _query)
              : searching
                  ? _SearchResults(results: results, lang: widget.lang)
                  : _TopicList(grouped: grouped, lang: widget.lang),
        ),
      ],
    );
  }
}

class _SearchResults extends StatelessWidget {
  final List<Article> results;
  final String lang;
  const _SearchResults({required this.results, required this.lang});

  @override
  Widget build(BuildContext context) {
    final s = S(lang);
    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            s.noResults,
            style: const TextStyle(color: AppTheme.muted, fontSize: 16),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _ArticleCard(article: results[i], lang: lang),
    );
  }
}

class _TopicList extends StatelessWidget {
  final Map<String, List<Article>> grouped;
  final String lang;
  const _TopicList({required this.grouped, required this.lang});

  @override
  Widget build(BuildContext context) {
    final s = S(lang);
    // Fundamentals first — a beginner opening this tab should land on
    // "what is SPNF", not on an alphabetical accident.
    if (grouped.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(s.contentPending,
              style: const TextStyle(color: AppTheme.muted)),
        ),
      );
    }
    const order = ['fundamentals', 'natural-inputs', 'practices', 'crops'];
    final topics = grouped.keys.toList()
      ..sort((a, b) {
        final ia = order.indexOf(a), ib = order.indexOf(b);
        return (ia == -1 ? 99 : ia).compareTo(ib == -1 ? 99 : ib);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final topic in topics) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
            child: Text(
              s.topicLabel(topic),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted,
                letterSpacing: 0.6,
              ),
            ),
          ),
          for (final article in grouped[topic]!) ...[
            _ArticleCard(article: article, lang: lang),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _ArticleCard extends StatelessWidget {
  final Article article;
  final String lang;
  const _ArticleCard({required this.article, required this.lang});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ArticleScreen(article: article, lang: lang),
        )),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}
