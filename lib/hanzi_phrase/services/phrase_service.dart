import 'package:chinese_english_dictionary/chinese_english_dictionary.dart';
import 'package:http/http.dart' as http;

class PhraseService {
  PhraseService({ChineseEnglishDictionary? dictionary, http.Client? client})
    : _dictionary = dictionary ?? ChineseEnglishDictionary(),
      _client = client ?? http.Client();

  final ChineseEnglishDictionary _dictionary;
  final http.Client _client;

  Future<List<String>> loadPhraseCandidates({
    required String character,
    required int phraseLength,
  }) async {
    final onlineMatches = await _loadPhraseCandidatesFromWeb(
      character: character,
      phraseLength: phraseLength,
    );
    if (onlineMatches.isNotEmpty) {
      return onlineMatches;
    }

    return _loadPhraseCandidatesFromDictionary(
      character: character,
      phraseLength: phraseLength,
    );
  }

  Future<List<String>> _loadPhraseCandidatesFromWeb({
    required String character,
    required int phraseLength,
  }) async {
    try {
      final encodedCharacter = Uri.encodeComponent(character);
      final uri = Uri.parse(
        'https://zuci.gushici.net/${encodedCharacter}_zuci/',
      );
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                  '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        return [];
      }

      final matches = RegExp(
        r"<li><a [^>]*>(.*?)</a></li>",
        caseSensitive: false,
      ).allMatches(response.body);

      final seen = <String>{};
      final phrases = <String>[];

      for (final match in matches) {
        final raw = match.group(1);
        if (raw == null) {
          continue;
        }

        final plainText = raw
            .replaceAll(RegExp(r'<[^>]+>'), '')
            .replaceAll('&nbsp;', '')
            .replaceAll(RegExp(r'\s+'), '');

        if (isValidPhrase(plainText, character, phraseLength) &&
            seen.add(plainText)) {
          phrases.add(plainText);
        }
      }

      return phrases;
    } catch (_) {
      return [];
    }
  }

  Future<List<String>> _loadPhraseCandidatesFromDictionary({
    required String character,
    required int phraseLength,
  }) async {
    final entries = await _dictionary.getEntries();
    final seen = <String>{};
    final matches = <String>[];

    for (final entry in entries) {
      if (isValidPhrase(entry, character, phraseLength) && seen.add(entry)) {
        matches.add(entry);
      }
    }

    matches.sort((a, b) {
      final lengthCompare = a.length.compareTo(b.length);
      if (lengthCompare != 0) {
        return lengthCompare;
      }
      return a.compareTo(b);
    });
    return matches;
  }
}

bool isHanzi(String text) {
  if (text.isEmpty) {
    return false;
  }

  final rune = text.runes.first;
  return (rune >= 0x4E00 && rune <= 0x9FFF) ||
      (rune >= 0x3400 && rune <= 0x4DBF) ||
      (rune >= 0xF900 && rune <= 0xFAFF);
}

bool isValidPhrase(String phrase, String character, int expectedLength) {
  if (!phrase.contains(character)) {
    return false;
  }
  if (phrase == character) {
    return false;
  }
  if (phrase.length != expectedLength) {
    return false;
  }
  if (RegExp(r'[A-Za-z0-9]').hasMatch(phrase)) {
    return false;
  }
  return true;
}
