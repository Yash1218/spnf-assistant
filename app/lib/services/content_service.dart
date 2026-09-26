import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/foundation.dart' show kReleaseMode;
import '../models/article.dart';

/// Loads the knowledge base bundled into the APK and searches it on-device.
///
/// Everything here works with no connectivity — this is what makes the app
/// useful to a farmer standing in a field with no signal.
///
/// ## Why this search is simpler than the backend's
///
/// The backend's TF-IDF + alias ranking feeds retrieved articles to the model,
/// so its precision directly determines answer quality; it has a retrieval suite
/// and is the single source of truth for that path.
///
/// This one only powers the Learn tab's search box, where the user reads the
/// result themselves and can see it was a poor match. Duplicating the full
/// ranking here would mean two implementations that must stay in lockstep
/// forever — a real maintenance trap for the sake of a browse feature.
/// So: substring and token matching, deliberately.
class ContentService {
  ContentService({this.allowDrafts = false, AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;
  final AssetBundle _bundle;
  final bool allowDrafts;
  static final ContentService instance = ContentService(
    allowDrafts: !kReleaseMode &&
        const bool.fromEnvironment('ALLOW_DRAFT_CONTENT'),
  );

  List<Article> _articles = const [];
  bool _loaded = false;

  bool get isLoaded => _loaded;
  int get articleCount => _articles.length;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await _bundle.loadString('assets/index.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _articles = (data['articles'] as List)
        .map((e) => Article.fromJson(e as Map<String, dynamic>))
        .where((article) => allowDrafts || article.eligible)
        .toList();
    _loaded = true;
  }

  /// All articles in [lang], grouped by topic, for the Learn tab.
  Map<String, List<Article>> byTopic(String lang) {
    final grouped = <String, List<Article>>{};
    for (final article in _articles.where((a) => a.lang == lang)) {
      grouped.putIfAbsent(article.topic, () => []).add(article);
    }
    for (final list in grouped.values) {
      list.sort((a, b) => a.title.compareTo(b.title));
    }
    return grouped;
  }

  Article? byId(String id, String lang) {
    for (final article in _articles) {
      if (article.id == id && article.lang == lang) return article;
    }
    // Fall back to the other language rather than showing nothing — the
    // corpus may cover a topic in only one language.
    for (final article in _articles) {
      if (article.id == id) return article;
    }
    return null;
  }

  /// Offline search for the Learn tab.
  List<Article> search(String query, String lang) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return const [];

    final terms = trimmed.split(RegExp(r'\s+')).where((t) => t.length > 1);
    final scored = <Article, int>{};

    for (final article in _articles.where((a) => a.lang == lang)) {
      final title = article.title.toLowerCase();
      final body = article.body.toLowerCase();
      // Word-boundary split, so "jeevamrut" matches the title word
      // "jeevamrut" but not the word "ghanajeevamrut".
      //
      // \p{M} is essential, not optional: Devanagari matras (ी ा ृ) are
      // combining marks, not letters. Without \p{M} this splits "जीवामृत"
      // into ज, व, म, त and word matching collapses for all Marathi content.
      final titleWords =
          title.split(RegExp(r'[^\p{L}\p{N}\p{M}]+', unicode: true));
      final idWords = article.id.toLowerCase().split('-');
      var score = 0;

      for (final term in terms) {
        // Exact identity match is by far the strongest signal, and it is what
        // separates near-names. "ghanajeevamrut" contains "jeevamrut" as a
        // substring and its title mentions Jeevamrut, so substring scoring
        // alone ranks the solid-form article above the liquid one for the
        // query "jeevamrut" — which sends a farmer to the wrong recipe.
        if (idWords.contains(term)) score += 15;
        if (titleWords.contains(term)) score += 10;
        if (article.aliases.contains(term)) score += 8;

        // Partial matches still count, but weakly enough that they cannot
        // outrank an exact hit on another article.
        if (!titleWords.contains(term) && title.contains(term)) score += 2;
        if (!article.aliases.contains(term) &&
            article.aliases.any((a) => a.contains(term))) {
          score += 1;
        }
        if (body.contains(term)) score += 1;
      }
      if (score > 0) scored[article] = score;
    }

    final results = scored.keys.toList()
      ..sort((a, b) => scored[b]!.compareTo(scored[a]!));
    return results;
  }
}
