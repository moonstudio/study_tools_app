import 'dart:convert';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';

class PronunciationResult {
  const PronunciationResult({required this.usedOnlineAudio});

  final bool usedOnlineAudio;
}

class PronunciationService {
  PronunciationService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final _tts = FlutterTts();
  final _audioPlayer = AudioPlayer();
  final http.Client _client;
  final bool _ownsClient;
  final _pronunciationCache = <String, String?>{};

  bool maleVoiceApplied = false;

  Future<void> configure({required double speechRate}) async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(speechRate);
    await _tts.setPitch(0.9);
    await _tts.awaitSpeakCompletion(true);
    await _tryUseMaleEnglishVoice();
  }

  Future<void> _tryUseMaleEnglishVoice() async {
    try {
      final voices = await _tts.getVoices;
      if (voices is! List) {
        return;
      }

      Map<String, String>? fallbackEnglishVoice;
      Map<String, String>? maleEnglishVoice;

      for (final item in voices) {
        if (item is! Map) {
          continue;
        }

        final name = '${item['name'] ?? ''}';
        final locale = '${item['locale'] ?? item['language'] ?? ''}';
        final searchable = '$name $locale'.toLowerCase();
        final isEnglish =
            searchable.contains('en-us') || searchable.contains('en_us');
        if (!isEnglish) {
          continue;
        }

        final voice = <String, String>{'name': name, 'locale': locale};
        fallbackEnglishVoice ??= voice;

        final looksMale =
            searchable.contains('male') ||
            searchable.contains('david') ||
            searchable.contains('mark') ||
            searchable.contains('daniel') ||
            searchable.contains('guy') ||
            searchable.contains('george') ||
            searchable.contains('james');

        if (looksMale) {
          maleEnglishVoice = voice;
          break;
        }
      }

      final voice = maleEnglishVoice ?? fallbackEnglishVoice;
      if (voice == null) {
        return;
      }

      await _tts.setVoice(voice);
      maleVoiceApplied = maleEnglishVoice != null;
    } catch (_) {
      maleVoiceApplied = false;
    }
  }

  Future<PronunciationResult> speakWordOnce(
    String word, {
    required double speechRate,
  }) async {
    final audioUrl = await _getOnlinePronunciationUrl(word);
    await _audioPlayer.stop();
    await _tts.stop();

    if (audioUrl != null) {
      try {
        await _audioPlayer.setUrl(audioUrl);
        await _audioPlayer.play();
        await _audioPlayer.processingStateStream.firstWhere(
          (state) => state == ProcessingState.completed,
        );
        return const PronunciationResult(usedOnlineAudio: true);
      } catch (_) {
        // Fall back to local TTS when playback fails.
      }
    }

    await _tts.setSpeechRate(speechRate);
    await _tts.speak(word);
    return const PronunciationResult(usedOnlineAudio: false);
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
          .timeout(const Duration(seconds: 6));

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
      // Fall back to local TTS when online pronunciation is unavailable.
    }

    _pronunciationCache[normalizedWord] = null;
    return null;
  }

  Future<void> stop() async {
    await _audioPlayer.stop();
    await _tts.stop();
  }

  Future<void> dispose() async {
    await _audioPlayer.dispose();
    await _tts.stop();
    if (_ownsClient) {
      _client.close();
    }
  }
}
