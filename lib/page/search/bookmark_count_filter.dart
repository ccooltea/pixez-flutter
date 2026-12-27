class BookmarkCountFilter {
  final int? min;
  final int? max;

  const BookmarkCountFilter({this.min, this.max});

  static const BookmarkCountFilter none = BookmarkCountFilter();

  static const List<int> quickPresets = [100, 500, 1000, 5000, 10000];

  bool get isActive => min != null || max != null;

  bool matches(int totalBookmarks) {
    if (min != null && totalBookmarks < min!) {
      return false;
    }
    if (max != null && totalBookmarks > max!) {
      return false;
    }
    return true;
  }

  factory BookmarkCountFilter.normalized({int? min, int? max}) {
    int? nMin = (min != null && min >= 0) ? min : null;
    int? nMax = (max != null && max >= 0) ? max : null;
    if (nMin != null && nMax != null && nMin > nMax) {
      final tmp = nMin;
      nMin = nMax;
      nMax = tmp;
    }
    if (nMin == 0) {
      nMin = null;
    }
    return BookmarkCountFilter(min: nMin, max: nMax);
  }

  static int? parseInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(trimmed);
    return (parsed != null && parsed >= 0) ? parsed : null;
  }

  String formatRange() {
    if (min != null && max != null) {
      return '$min ~ $max';
    }
    if (min != null) {
      return '≥ $min';
    }
    if (max != null) {
      return '≤ $max';
    }
    return '';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BookmarkCountFilter && other.min == min && other.max == max;
  }

  @override
  int get hashCode => Object.hash(min, max);

  @override
  String toString() => 'BookmarkCountFilter(min: $min, max: $max)';
}
