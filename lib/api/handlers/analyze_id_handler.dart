import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../services/ocr_service.dart';
import '../../services/face_recognition_service.dart';

/// Analyze ID card: Extract all text, photo, and optionally compare with live face
Future<Response> analyzeIdHandler(Request request) async {
  try {
    if (!request.isMultipartForm) {
      return Response.json(
        {
          'success': false,
          'error': 'INVALID_REQUEST',
          'message': 'Request must be multipart/form-data',
        },
        status: 400,
      );
    }

    File? idCardImage;
    File? liveFaceImage;
    bool compareFaces = false;

    await for (final part in request.multipartFormData) {
      if (part.name == 'id_card') {
        final content = await part.readBytes();
        idCardImage = File('temp_id_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await idCardImage.writeAsBytes(content);
      } else if (part.name == 'live_face') {
        final content = await part.readBytes();
        liveFaceImage = File('temp_face_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await liveFaceImage.writeAsBytes(content);
        compareFaces = true;
      }
    }

    if (idCardImage == null) {
      return Response.json(
        {
          'success': false,
          'error': 'MISSING_PARAMETER',
          'message': 'id_card parameter is required',
        },
        status: 400,
      );
    }

    final ocrService = OcrService();
    final faceService = FaceRecognitionService();

    // Step 1: Extract all text from ID card
    final ocrResult = await ocrService.extractTextFromId(idCardImage);

    if (!ocrResult['success']) {
      _cleanupFiles([idCardImage, if (liveFaceImage != null) liveFaceImage]);
      return Response.json(
        {
          'success': false,
          'error': 'OCR_FAILED',
          'message': ocrResult['error'],
        },
        status: 400,
      );
    }

    // Step 2: Extract photo from ID card
    final photoResult = await ocrService.extractIdPhoto(idCardImage);

    final response = <String, dynamic>{
      'success': true,
      'idCard': {
        'rawText': ocrResult['rawText'],
        'parsedData': ocrResult['parsedData'],
        'allLines': ocrResult['allLines'],
        'confidence': ocrResult['confidence'],
      },
    };

    // Step 3: If photo extracted successfully, add to response
    if (photoResult['success']) {
      response['idCard']['photoExtracted'] = true;
      response['idCard']['photoBounds'] = photoResult['bounds'];

      // Step 4: If live face provided, compare with ID photo
      if (compareFaces && liveFaceImage != null) {
        try {
          final idPhotoFile = photoResult['photoFile'] as File;

          // Extract embeddings from both faces
          final idPhotoEmbedding = await faceService.extractFaceEmbedding(idPhotoFile);
          final liveFaceEmbedding = await faceService.extractFaceEmbedding(liveFaceImage);

          // Compare faces
          final similarity = faceService.compareFaces(idPhotoEmbedding, liveFaceEmbedding);
          final threshold = 0.60;
          final matched = similarity >= threshold;

          response['faceComparison'] = {
            'matched': matched,
            'similarity': similarity,
            'confidence': matched ? 0.85 + (similarity - threshold) * 0.3 : 0.5,
            'threshold': threshold,
            'message': matched
                ? 'Live face matches ID card photo'
                : 'Live face does not match ID card photo',
          };

          // Cleanup ID photo
          if (idPhotoFile.existsSync()) {
            idPhotoFile.deleteSync();
          }
        } catch (e) {
          response['faceComparison'] = {
            'error': 'COMPARISON_FAILED',
            'message': 'Failed to compare faces: $e',
          };
        }
      }
    } else {
      response['idCard']['photoExtracted'] = false;
      response['idCard']['photoError'] = photoResult['error'];
    }

    _cleanupFiles([idCardImage, if (liveFaceImage != null) liveFaceImage]);

    return Response.json(response);
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'ID analysis failed: $e',
      },
      status: 500,
    );
  }
}

void _cleanupFiles(List<File> files) {
  for (final file in files) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {}
  }
}
