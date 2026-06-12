import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'word_extractor.dart';

class WordOcrService {
  WordOcrService()
    : _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _textRecognizer;

  Future<List<String>> recognizeWords(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    return extractEnglishWords(recognizedText.text);
  }

  Future<void> close() => _textRecognizer.close();
}
