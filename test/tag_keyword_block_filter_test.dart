import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/page/search/tag_keyword_block_filter.dart';

void main() {
  group('TagKeywordBlockFilter', () {
    test('none is inactive and allows all tags', () {
      const filter = TagKeywordBlockFilter.none;
      expect(filter.isActive, isFalse);
      expect(
        filter.allowsTags([
          (name: 'R-18', translatedName: null),
          (name: 'オリジナル', translatedName: 'original'),
        ]),
        isTrue,
      );
      expect(filter.formatSummary(), '');
    });

    test('matches tag name and translatedName case-insensitively', () {
      final filter = TagKeywordBlockFilter.normalized(['ai', 'furry']);
      expect(filter.isActive, isTrue);
      expect(
        filter.allowsTags([(name: 'AI生成', translatedName: null)]),
        isFalse,
      );
      expect(
        filter.allowsTags([(name: 'ケモノ', translatedName: 'Furry Art')]),
        isFalse,
      );
      expect(
        filter.allowsTags([(name: '風景', translatedName: 'landscape')]),
        isTrue,
      );
    });

    test('supports OR matching across multiple keywords', () {
      final filter = TagKeywordBlockFilter.fromInput('R-18G, gore');
      expect(
        filter.allowsTags([(name: 'オリジナル', translatedName: null)]),
        isTrue,
      );
      expect(filter.allowsTags([(name: 'R-18G', translatedName: null)]), isFalse);
      expect(
        filter.allowsTags([(name: '血', translatedName: 'mild gore')]),
        isFalse,
      );
    });

    test('parseKeywords splits on common ASCII and CJK separators', () {
      expect(
        TagKeywordBlockFilter.parseKeywords('a b,c，d、e;f；g\nh'),
        ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
      );
      expect(TagKeywordBlockFilter.parseKeywords('   ,，、\n '), isEmpty);
    });

    test('normalized trims and deduplicates case-insensitively preserving order', () {
      final filter = TagKeywordBlockFilter.normalized([
        '  AI  ',
        '',
        'ai',
        'R-18',
        'r-18',
        'Comic',
      ]);
      expect(filter.keywords, ['AI', 'R-18', 'Comic']);
      expect(filter.formatSummary(), 'AI, R-18, Comic');
    });

    test('addFromInput and removeKeyword return updated immutable filters', () {
      final initial = TagKeywordBlockFilter.fromInput('AI');
      final added = initial.addFromInput('ai, R-18G，漫画');
      expect(initial.keywords, ['AI']);
      expect(added.keywords, ['AI', 'R-18G', '漫画']);
      expect(added.addFromInput('   '), equals(added));

      final removed = added.removeKeyword('r-18g');
      expect(removed.keywords, ['AI', '漫画']);
      expect(
        removed.removeKeyword('AI').removeKeyword('漫画'),
        TagKeywordBlockFilter.none,
      );
    });

    test('equality and hashCode match keyword list', () {
      final a = TagKeywordBlockFilter.normalized(['AI', 'R-18']);
      final b = TagKeywordBlockFilter.fromInput('AI, R-18');
      final c = TagKeywordBlockFilter.normalized(['AI', 'R-18G']);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });
}
