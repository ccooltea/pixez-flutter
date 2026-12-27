import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/page/novel/search/novel_text_length_filter.dart';

void main() {
  group('NovelTextLengthFilter', () {
    test('none is inactive and matches any text length', () {
      const filter = NovelTextLengthFilter.none;
      expect(filter.isActive, isFalse);
      expect(filter.matches(0), isTrue);
      expect(filter.matches(5000), isTrue);
      expect(filter.matches(200000), isTrue);
      expect(filter.formatRange(), '');
    });

    test('min-only filter applies inclusive lower bound', () {
      const filter = NovelTextLengthFilter(min: 5000);
      expect(filter.isActive, isTrue);
      expect(filter.matches(4999), isFalse);
      expect(filter.matches(5000), isTrue);
      expect(filter.matches(5001), isTrue);
      expect(filter.formatRange(), '≥ 5000');
    });

    test('max-only filter applies inclusive upper bound', () {
      const filter = NovelTextLengthFilter(max: 10000);
      expect(filter.isActive, isTrue);
      expect(filter.matches(0), isTrue);
      expect(filter.matches(10000), isTrue);
      expect(filter.matches(10001), isFalse);
      expect(filter.formatRange(), '≤ 10000');
    });

    test('range filter applies inclusive bounds', () {
      const filter = NovelTextLengthFilter(min: 3000, max: 10000);
      expect(filter.isActive, isTrue);
      expect(filter.matches(2999), isFalse);
      expect(filter.matches(3000), isTrue);
      expect(filter.matches(6500), isTrue);
      expect(filter.matches(10000), isTrue);
      expect(filter.matches(10001), isFalse);
      expect(filter.formatRange(), '3000 ~ 10000');
    });

    test('normalized handles zeros, swaps, and negative values', () {
      expect(
        NovelTextLengthFilter.normalized(min: null, max: null),
        NovelTextLengthFilter.none,
      );
      expect(
        NovelTextLengthFilter.normalized(min: 0, max: null),
        NovelTextLengthFilter.none,
      );
      expect(
        NovelTextLengthFilter.normalized(min: 0, max: 5000),
        const NovelTextLengthFilter(max: 5000),
      );
      expect(
        NovelTextLengthFilter.normalized(min: 10000, max: 3000),
        const NovelTextLengthFilter(min: 3000, max: 10000),
      );
      expect(
        NovelTextLengthFilter.normalized(min: 5000, max: 0),
        const NovelTextLengthFilter(max: 5000),
      );
      expect(
        NovelTextLengthFilter.normalized(min: null, max: 0),
        const NovelTextLengthFilter(max: 0),
      );
      expect(
        NovelTextLengthFilter.normalized(min: -10, max: -5),
        NovelTextLengthFilter.none,
      );
      expect(
        NovelTextLengthFilter.normalized(min: -10, max: 3000),
        const NovelTextLengthFilter(max: 3000),
      );
      expect(
        NovelTextLengthFilter.normalized(min: 3000, max: -1),
        const NovelTextLengthFilter(min: 3000),
      );
    });

    test('parseInput handles valid and invalid strings', () {
      expect(NovelTextLengthFilter.parseInput(''), isNull);
      expect(NovelTextLengthFilter.parseInput('   '), isNull);
      expect(NovelTextLengthFilter.parseInput('0'), 0);
      expect(NovelTextLengthFilter.parseInput(' 12345 '), 12345);
      expect(NovelTextLengthFilter.parseInput('-5'), isNull);
      expect(NovelTextLengthFilter.parseInput('abc'), isNull);
      expect(NovelTextLengthFilter.parseInput('12.3'), isNull);
    });

    test('equality and hashCode match field values', () {
      const a = NovelTextLengthFilter(min: 3000, max: 10000);
      const b = NovelTextLengthFilter(min: 3000, max: 10000);
      const c = NovelTextLengthFilter(min: 3000, max: 20000);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });
}
