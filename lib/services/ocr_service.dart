import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  static final OcrService _instance = OcrService._internal();
  factory OcrService() => _instance;
  OcrService._internal();

  final TextRecognizer _textRecognizer = TextRecognizer();

  /// Extract text from ID card image
  Future<Map<String, dynamic>> extractTextFromId(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      final rawText = recognizedText.text;
      final cleanedText = _cleanOcrText(rawText);

      return {
        'success': true,
        'rawText': rawText,
        'cleanedText': cleanedText,
        'confidence': _calculateConfidence(recognizedText),
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'OCR failed: $e',
      };
    }
  }

  /// Clean OCR text by correcting common misreads
  String _cleanOcrText(String text) {
    return text
        .replaceAll(RegExp(r'[Oo]'), '0')
        .replaceAll(RegExp(r'[IlL|!]'), '1')
        .replaceAll(RegExp(r'[Ss\$]'), '5')
        .replaceAll(RegExp(r'[Zz]'), '2')
        .replaceAll(RegExp(r'[Bb]'), '8')
        .replaceAll(RegExp(r'[Gg&]'), '9')
        .replaceAll(RegExp(r'[Aa@]'), '4')
        .replaceAll(RegExp(r'[Tt\+]'), '7');
  }

  /// Calculate confidence score from recognized text
  double _calculateConfidence(RecognizedText recognizedText) {
    if (recognizedText.blocks.isEmpty) return 0.0;

    double totalConfidence = 0.0;
    int count = 0;

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        // ML Kit doesn't provide confidence directly, estimate based on text quality
        final hasDigits = RegExp(r'\d').hasMatch(line.text);
        final hasLetters = RegExp(r'[a-zA-Z]').hasMatch(line.text);
        
        if (hasDigits || hasLetters) {
          totalConfidence += 0.85; // Assume good confidence if text is readable
          count++;
        }
      }
    }

    return count > 0 ? totalConfidence / count : 0.0;
  }

  /// Extract student ID patterns from text
  List<String> extractIdPatterns(String text) {
    final patterns = <String>[];

    // Pattern 1: XX-X-XXXX format
    final pattern1 = RegExp(r'\d{2}-\d{1}-\d{4}');
    patterns.addAll(pattern1.allMatches(text).map((m) => m.group(0)!));

    // Pattern 2: 7 consecutive digits
    final digitsOnly = text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length >= 7) {
      for (int i = 0; i <= digitsOnly.length - 7; i++) {
        patterns.add(digitsOnly.substring(i, i + 7));
      }
    }

    return patterns;
  }

  void dispose() {
    _textRecognizer.close();
  }
}
