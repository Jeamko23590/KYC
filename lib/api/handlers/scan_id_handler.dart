import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../services/ocr_service.dart';
import '../../services/student_database.dart';

Future<Response> scanIdHandler(Request request) async {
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

    File? imageFile;

    await for (final part in request.multipartFormData) {
      if (part.name == 'image') {
        final content = await part.readBytes();
        imageFile = File('temp_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await imageFile.writeAsBytes(content);
        break;
      }
    }

    if (imageFile == null) {
      return Response.json(
        {
          'success': false,
          'error': 'MISSING_PARAMETER',
          'message': 'image parameter is required',
        },
        status: 400,
      );
    }

    final ocrService = OcrService();
    final ocrResult = await ocrService.extractTextFromId(imageFile);

    if (!ocrResult['success']) {
      imageFile.deleteSync();
      return Response.json(
        {
          'success': false,
          'error': 'OCR_FAILED',
          'message': ocrResult['error'],
        },
        status: 400,
      );
    }

    final db = StudentDatabase();
    final studentId = db.findValidStudentId(ocrResult['cleanedText']);

    imageFile.deleteSync();

    if (studentId == null) {
      return Response.json(
        {
          'success': false,
          'error': 'ID_NOT_DETECTED',
          'message': 'No valid student ID found in image',
          'details': {
            'rawText': ocrResult['rawText'],
            'cleanedText': ocrResult['cleanedText'],
          },
        },
        status: 404,
      );
    }

    final student = db.getStudentById(studentId);

    return Response.json({
      'success': true,
      'studentId': studentId,
      'displayId': student?.displayId ?? studentId,
      'rawText': ocrResult['rawText'],
      'confidence': ocrResult['confidence'],
    });
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'ID scanning failed: $e',
      },
      status: 500,
    );
  }
}
