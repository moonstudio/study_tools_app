List<String> extractEnglishWords(String text) {
  final matches = RegExp(r"[A-Za-z]+(?:'[A-Za-z]+)?").allMatches(text);
  final words = <String>[];
  final seen = <String>{};

  for (final match in matches) {
    final rawWord = match.group(0);
    if (rawWord == null) {
      continue;
    }

    final word = rawWord.toLowerCase();
    if (word.length < 2 || seen.contains(word)) {
      continue;
    }

    seen.add(word);
    words.add(word);
  }

  return words;
}
