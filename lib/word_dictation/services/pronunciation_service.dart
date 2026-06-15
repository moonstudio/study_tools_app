import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';

class PronunciationResult {
  const PronunciationResult({
    required this.usedOnlineAudio,
    required this.played,
  });

  final bool usedOnlineAudio;
  final bool played;
}

class PronunciationService {
  PronunciationService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final _audioPlayer = AudioPlayer();
  final http.Client _client;
  final bool _ownsClient;
  final _pronunciationCache = <String, String?>{};

  Future<PronunciationResult> speakWordOnce(String word) async {
    final audioUrl = await _getOnlinePronunciationUrl(word);
    await _audioPlayer.stop();

    if (audioUrl != null) {
      try {
        await _audioPlayer.setUrl(audioUrl);
        await _audioPlayer.play();
        await _audioPlayer.processingStateStream.firstWhere(
          (state) => state == ProcessingState.completed,
        );
        return const PronunciationResult(usedOnlineAudio: true, played: true);
      } catch (_) {
        return const PronunciationResult(usedOnlineAudio: false, played: false);
      }
    }

    return const PronunciationResult(usedOnlineAudio: false, played: false);
  }

  Future<String?> _getOnlinePronunciationUrl(String word) async {
    final normalizedWord = word.toLowerCase();
    if (_pronunciationCache.containsKey(normalizedWord)) {
      return _pronunciationCache[normalizedWord];
    }

    try {
      final uri = Uri.https(
        'api.dictionaryapi.dev',
        '/api/v2/entries/en/$normalizedWord',
      );
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 3));

      if (response.statusCode != 200) {
        _pronunciationCache[normalizedWord] = null;
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        _pronunciationCache[normalizedWord] = null;
        return null;
      }

      for (final entry in decoded) {
        if (entry is! Map || entry['phonetics'] is! List) {
          continue;
        }

        for (final phonetic in entry['phonetics']) {
          if (phonetic is! Map) {
            continue;
          }

          final rawAudio = '${phonetic['audio'] ?? ''}'.trim();
          if (rawAudio.isEmpty) {
            continue;
          }

          final audioUrl = rawAudio.startsWith('//')
              ? 'https:$rawAudio'
              : rawAudio.startsWith('http')
              ? rawAudio
              : null;

          if (audioUrl != null) {
            _pronunciationCache[normalizedWord] = audioUrl;
            return audioUrl;
          }
        }
      }
    } catch (_) {
      // Treat unavailable online pronunciation as unplayed.
    }

    _pronunciationCache[normalizedWord] = null;
    return null;
  }

  Future<void> stop() async {
    await _audioPlayer.stop();
  }

  Future<void> dispose() async {
    await _audioPlayer.dispose();
    if (_ownsClient) {
      _client.close();
    }
  }
}
