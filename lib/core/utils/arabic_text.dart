/// Arabic-aware text normalization for search.
class ArabicText {
  ArabicText._();

  static final _diacritics = RegExp('[\u064B-\u065F\u0670\u0640]');

  static String normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(_diacritics, '')
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// True if every word of [query] appears somewhere in [haystack].
  static bool matches(String haystack, String query) {
    final h = normalize(haystack);
    final words = normalize(query).split(' ').where((w) => w.isNotEmpty);
    for (final w in words) {
      if (!h.contains(w)) return false;
    }
    return true;
  }
}
