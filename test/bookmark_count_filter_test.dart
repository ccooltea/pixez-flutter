import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/page/search/bookmark_count_filter.dart';

void main() {
  group('BookmarkCountFilter', () {
    test('none is inactive and matches any bookmark count', () {
      const filter = BookmarkCountFilter.none;
      expect(filter.isActive, isFalse);
      expect(filter.matches(0), isTrue);
      expect(filter.matches(100), isTrue);
      expect(filter.matches(100000), isTrue);
      expect(filter.formatRange(), '');
    });

    test('min-only filter applies inclusive lower bound', () {
      const filter = BookmarkCountFilter(min: 500);
      expect(filter.isActive, isTrue);
      expect(filter.matches(499), isFalse);
      expect(filter.matches(500), isTrue);
      expect(filter.matches(501), isTrue);
      expect(filter.formatRange(), '≥ 500');
    });

    test('max-only filter applies inclusive upper bound', () {
      const filter = BookmarkCountFilter(max: 1000);
      expect(filter.isActive, isTrue);
      expect(filter.matches(0), isTrue);
      expect(filter.matches(1000), isTrue);
      expect(filter.matches(1001), isFalse);
      expect(filter.formatRange(), '≤ 1000');
    });

    test('range filter applies inclusive bounds', () {
      const filter = BookmarkCountFilter(min: 500, max: 1000);
      expect(filter.isActive, isTrue);
      expect(filter.matches(499), isFalse);
      expect(filter.matches(500), isTrue);
      expect(filter.matches(750), isTrue);
      expect(filter.matches(1000), isTrue);
      expect(filter.matches(1001), isFalse);
      expect(filter.formatRange(), '500 ~ 1000');
    });

    test('normalized handles zeros, swaps, and negative values', () {
      expect(
        BookmarkCountFilter.normalized(min: null, max: null),
        BookmarkCountFilter.none,
      );
      expect(
        BookmarkCountFilter.normalized(min: 0, max: null),
        BookmarkCountFilter.none,
      );
      expect(
        BookmarkCountFilter.normalized(min: 0, max: 100),
        const BookmarkCountFilter(max: 100),
      );
      expect(
        BookmarkCountFilter.normalized(min: 500, max: 100),
        const BookmarkCountFilter(min: 100, max: 500),
      );
      expect(
        BookmarkCountFilter.normalized(min: 500, max: 0),
        const BookmarkCountFilter(max: 500),
      );
      expect(
        BookmarkCountFilter.normalized(min: null, max: 0),
        const BookmarkCountFilter(max: 0),
      );
      expect(
        BookmarkCountFilter.normalized(min: -10, max: -5),
        BookmarkCountFilter.none,
      );
      expect(
        BookmarkCountFilter.normalized(min: -10, max: 200),
        const BookmarkCountFilter(max: 200),
      );
      expect(
        BookmarkCountFilter.normalized(min: 200, max: -1),
        const BookmarkCountFilter(min: 200),
      );
    });

    test('parseInput handles valid and invalid strings', () {
      expect(BookmarkCountFilter.parseInput(''), isNull);
      expect(BookmarkCountFilter.parseInput('   '), isNull);
      expect(BookmarkCountFilter.parseInput('0'), 0);
      expect(BookmarkCountFilter.parseInput(' 1234 '), 1234);
      expect(BookmarkCountFilter.parseInput('-5'), isNull);
      expect(BookmarkCountFilter.parseInput('abc'), isNull);
      expect(BookmarkCountFilter.parseInput('12.3'), isNull);
    });

    test('equality and hashCode match field values', () {
      const a = BookmarkCountFilter(min: 100, max: 500);
      const b = BookmarkCountFilter(min: 100, max: 500);
      const c = BookmarkCountFilter(min: 100, max: 600);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });
}
