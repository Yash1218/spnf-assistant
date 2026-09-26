import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spnf_assistant/models/article.dart';
import 'package:spnf_assistant/services/content_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Article article(Map<String, dynamic> extra) => Article.fromJson({
        'id': 'fixture',
        'lang': 'en',
        'title': 'Fixture',
        ...extra,
      });

  test('legacy reviewed boolean cannot publish content without review status', () {
    final legacy = article({'reviewed': true});
    expect(legacy.eligible, isFalse);
    expect(legacy.reviewed, isFalse);
  });

  test('source checking and expert approval remain distinct', () {
    final checked = article({'reviewStatus': 'source-backed'});
    expect(checked.eligible, isTrue);
    expect(checked.reviewed, isFalse);
    final reviewed = article({'reviewStatus': 'expert-reviewed'});
    expect(reviewed.eligible, isTrue);
    expect(reviewed.reviewed, isTrue);
    expect(article({'reviewStatus': 'unknown'}).eligible, isFalse);
  });

  test('normal browsing, direct access and search exclude draft fixtures', () async {
    final normal = ContentService(bundle: _DraftBundle());
    final preview = ContentService(allowDrafts: true, bundle: _DraftBundle());
    await normal.load();
    await preview.load();
    for (final lang in ['en', 'mr']) {
      final drafts = preview.byTopic(lang).values.expand((a) => a).where((a) => !a.eligible);
      expect(drafts, isNotEmpty);
      for (final draft in drafts) {
        expect(normal.byId(draft.id, lang), isNull);
        expect(normal.search(draft.title, lang).any((a) => a.id == draft.id), isFalse);
      }
      expect(normal.byTopic(lang).values.expand((a) => a).every((a) => a.eligible), isTrue);
    }
  });
}

class _DraftBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode({
      'articles': [
        for (final lang in ['en', 'mr'])
          {'id': 'draft', 'lang': lang, 'title': 'Draft', 'reviewStatus': 'draft'},
      ],
    })));
    return ByteData.sublistView(bytes);
  }
}
