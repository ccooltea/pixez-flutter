class TagKeywordBlockFilter {
  final List<String> keywords;

  const TagKeywordBlockFilter({this.keywords = const []});

  static const TagKeywordBlockFilter none = TagKeywordBlockFilter();

  static final RegExp _separatorPattern = RegExp(r'[\s,，、;；\n]+');

  bool get isActive => keywords.isNotEmpty;

  static List<String> parseKeywords(String raw) {
    final result = <String>[];
    for (final part in raw.split(_separatorPattern)) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty) {
        result.add(trimmed);
      }
    }
    return result;
  }

  factory TagKeywordBlockFilter.normalized(Iterable<String> rawKeywords) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in rawKeywords) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final lower = trimmed.toLowerCase();
      if (seen.add(lower)) {
        result.add(trimmed);
      }
    }
    if (result.isEmpty) {
      return TagKeywordBlockFilter.none;
    }
    return TagKeywordBlockFilter(keywords: List.unmodifiable(result));
  }

  factory TagKeywordBlockFilter.fromInput(String raw) {
    return TagKeywordBlockFilter.normalized(parseKeywords(raw));
  }

  TagKeywordBlockFilter addFromInput(String rawInput) {
    final added = parseKeywords(rawInput);
    if (added.isEmpty) {
      return this;
    }
    return TagKeywordBlockFilter.normalized([...keywords, ...added]);
  }

  TagKeywordBlockFilter removeKeyword(String keyword) {
    final target = keyword.trim().toLowerCase();
    return TagKeywordBlockFilter.normalized(
      keywords.where((k) => k.toLowerCase() != target),
    );
  }

  bool allowsTags(Iterable<({String name, String? translatedName})> tags) {
    if (keywords.isEmpty) {
      return true;
    }
    final lowerKeywords = keywords
        .map((k) => k.toLowerCase())
        .toList(growable: false);
    for (final tag in tags) {
      final nameLower = tag.name.toLowerCase();
      final translated = tag.translatedName;
      final translatedLower = (translated != null && translated.isNotEmpty)
          ? translated.toLowerCase()
          : null;
      for (final kw in lowerKeywords) {
        if (nameLower.contains(kw)) {
          return false;
        }
        if (translatedLower != null && translatedLower.contains(kw)) {
          return false;
        }
      }
    }
    return true;
  }

  String formatSummary() => keywords.join(', ');

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TagKeywordBlockFilter) return false;
    if (other.keywords.length != keywords.length) return false;
    for (var i = 0; i < keywords.length; i++) {
      if (other.keywords[i] != keywords[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(keywords);

  @override
  String toString() => 'TagKeywordBlockFilter(keywords: $keywords)';
}
