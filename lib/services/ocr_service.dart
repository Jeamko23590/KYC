import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

class OcrService {
  static final OcrService _instance = OcrService._internal();
  factory OcrService() => _instance;
  OcrService._internal();

  final TextRecognizer _textRecognizer = TextRecognizer();
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  /// Extract ALL text and details from ID card image
  Future<Map<String, dynamic>> extractTextFromId(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      final rawText = recognizedText.text;
      final cleanedText = _cleanOcrText(rawText);

      // Parse structured data from ID card
      final parsedData = _parseIdCardData(rawText, recognizedText);

      return {
        'success': true,
        'rawText': rawText,
        'cleanedText': cleanedText,
        'confidence': _calculateConfidence(recognizedText),
        'parsedData': parsedData,
        'allLines': _extractAllLines(recognizedText),
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'OCR failed: $e',
      };
    }
  }

  /// Extract photo from ID card and save it
  Future<Map<String, dynamic>> extractIdPhoto(File imageFile) async {
    try {
      // Detect face in ID card
      final inputImage = InputImage.fromFile(imageFile);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        return {
          'success': false,
          'error': 'No face detected in ID card',
        };
      }

      // Get the largest face (likely the ID photo)
      var largestFace = faces.first;
      for (final face in faces) {
        if (face.boundingBox.width * face.boundingBox.height >
            largestFace.boundingBox.width * largestFace.boundingBox.height) {
          largestFace = face;
        }
      }

      // Crop the face from ID card
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(bytes);

      if (image == null) {
        return {
          'success': false,
          'error': 'Failed to decode image',
        };
      }

      final bounds = largestFace.boundingBox;
      
      // Add padding around face
      final padding = 20;
      final x = (bounds.left - padding).clamp(0, image.width).toInt();
      final y = (bounds.top - padding).clamp(0, image.height).toInt();
      final width = (bounds.width + padding * 2).clamp(0, image.width - x).toInt();
      final height = (bounds.height + padding * 2).clamp(0, image.height - y).toInt();

      final croppedFace = img.copyCrop(image, x: x, y: y, width: width, height: height);

      // Save cropped face
      final tempPath = '${imageFile.parent.path}/id_photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final croppedFile = File(tempPath);
      await croppedFile.writeAsBytes(img.encodeJpg(croppedFace));

      return {
        'success': true,
        'photoPath': tempPath,
        'photoFile': croppedFile,
        'bounds': {
          'x': bounds.left,
          'y': bounds.top,
          'width': bounds.width,
          'height': bounds.height,
        },
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Photo extraction failed: $e',
      };
    }
  }

  /// Parse structured data from ID card text
  Map<String, dynamic> _parseIdCardData(String rawText, RecognizedText recognizedText) {
    final data = <String, dynamic>{};
    final lines = rawText.split('\n');

    // Extract common ID card fields
    for (final line in lines) {
      final lowerLine = line.toLowerCase();

      // Student ID
      if (lowerLine.contains('student') || lowerLine.contains('id')) {
        final idMatch = RegExp(r'\d{2}-\d{1}-\d{4}|\d{7,}').firstMatch(line);
        if (idMatch != null) {
          data['studentId'] = idMatch.group(0);
        }
      }

      // Name
      if (lowerLine.contains('name')) {
        final nameMatch = RegExp(r'name[:\s]+(.+)', caseSensitive: false).firstMatch(line);
        if (nameMatch != null) {
          data['name'] = nameMatch.group(1)?.trim();
        }
      }

      // Date of Birth
      if (lowerLine.contains('birth') || lowerLine.contains('dob') || lowerLine.contains('born')) {
        final dobMatch = RegExp(r'\d{1,2}[/-]\d{1,2}[/-]\d{2,4}').firstMatch(line);
        if (dobMatch != null) {
          data['dateOfBirth'] = dobMatch.group(0);
        }
      }

      // Department/Course
      if (lowerLine.contains('department') || lowerLine.contains('course') || lowerLine.contains('program')) {
        final deptMatch = RegExp(r'(?:department|course|program)[:\s]+(.+)', caseSensitive: false).firstMatch(line);
        if (deptMatch != null) {
          data['department'] = deptMatch.group(1)?.trim();
        }
      }

      // Year/Level
      if (lowerLine.contains('year') || lowerLine.contains('level')) {
        final yearMatch = RegExp(r'(?:year|level)[:\s]+(\d+)', caseSensitive: false).firstMatch(line);
        if (yearMatch != null) {
          data['year'] = yearMatch.group(1);
        }
      }

      // Address
      if (lowerLine.contains('address')) {
        final addressMatch = RegExp(r'address[:\s]+(.+)', caseSensitive: false).firstMatch(line);
        if (addressMatch != null) {
          data['address'] = addressMatch.group(1)?.trim();
        }
      }

      // Email
      final emailMatch = RegExp(r'[\w\.-]+@[\w\.-]+\.\w+').firstMatch(line);
      if (emailMatch != null) {
        data['email'] = emailMatch.group(0);
      }

      // Phone
      final phoneMatch = RegExp(r'[\+]?[\d\s\-\(\)]{10,}').firstMatch(line);
      if (phoneMatch != null && !data.containsKey('phone')) {
        final phone = phoneMatch.group(0)?.replaceAll(RegExp(r'[\s\-\(\)]'), '');
        if (phone != null && phone.length >= 10) {
          data['phone'] = phone;
        }
      }
    }

    return data;
  }

  /// Extract all text lines with positions
  List<Map<String, dynamic>> _extractAllLines(RecognizedText recognizedText) {
    final lines = <Map<String, dynamic>>[];

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        lines.add({
          'text': line.text,
          'bounds': {
            'left': line.boundingBox.left,
            'top': line.boundingBox.top,
            'width': line.boundingBox.width,
            'height': line.boundingBox.height,
          },
        });
      }
    }

    return lines;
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
    _faceDetector.close();
  }
}
