/// One knowledge-base article, as stored in the bundled index.json.
class Article {
  final String id;
  final String lang;
  final String title;
  final String topic;
  final List<String> audience;
  final List<String> aliases;
  final String body;

  /// False while the article is still `reviewed_by: PENDING` in the source
  /// markdown. Surfaced in the UI — unverified farming guidance must never
  /// look the same as verified guidance.
  final bool reviewed;
  final String reviewStatus;
  final List<Map<String, dynamic>> references;

  bool get eligible =>
      reviewStatus == 'source-backed' || reviewStatus == 'expert-reviewed';

  const Article({
    required this.id,
    required this.lang,
    required this.title,
    required this.topic,
    required this.audience,
    required this.aliases,
    required this.body,
    required this.reviewed,
    this.reviewStatus = 'draft',
    this.references = const [],
  });

  factory Article.fromJson(Map<String, dynamic> json) {
    // The index stores alias *tokens*, which is what local search needs.
    final aliasTokens = (json['aliasTokens'] as List?) ?? const [];
    return Article(
      id: json['id'] as String,
      lang: json['lang'] as String,
      title: json['title'] as String,
      topic: json['topic'] as String? ?? 'general',
      audience: ((json['audience'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      aliases: aliasTokens.map((e) => e.toString()).toList(),
      body: json['body'] as String? ?? '',
      reviewed: json['reviewStatus'] == 'expert-reviewed',
      reviewStatus: json['reviewStatus'] as String? ?? 'draft',
      references: ((json['references'] as List?) ?? const [])
          .map((entry) => Map<String, dynamic>.from(entry as Map))
          .toList(),
    );
  }
}

/// A chat turn. `sources` is empty for user messages.
class ChatMessage {
  final String text;
  final bool fromUser;
  final List<ArticleRef> sources;
  final bool isError;
  final bool cached;

  const ChatMessage({
    required this.text,
    required this.fromUser,
    this.sources = const [],
    this.isError = false,
    this.cached = false,
  });
}

/// A citation returned alongside an answer.
class ArticleRef {
  final String id;
  final String title;
  final bool reviewed;

  const ArticleRef({
    required this.id,
    required this.title,
    required this.reviewed,
  });

  factory ArticleRef.fromJson(Map<String, dynamic> json) => ArticleRef(
        id: json['id'] as String,
        title: json['title'] as String,
        reviewed: json['reviewed'] as bool? ?? false,
      );
}
