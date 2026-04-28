import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../services/ocr_service.dart';
import '../../services/face_recognition_service.dart';
import '../../services/student_database.dart';
import '../../models/verification_result.dart' as vr;

Future<Response> verifyHandler(Request request) async {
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

    File? idImage;
    File? faceImage;
    final livenessImages = <File>[];

    await for (final part in request.multipartFormData) {
      final content = await part.readBytes();
      final tempFile = File('temp_${DateTime.now().millisecondsSinceEpoch}_${part.name}.jpg');
      await tempFile.writeAsBytes(content);

      if (part.name == 'id_image') {
        idImage = tempFile;
      } else if (part.name == 'face_image') {
        faceImage = tempFile;
      } else if (part.name == 'liveness_images') {
        livenessImages.add(tempFile);
      }
    }

    if (idImage == null || faceImage == null) {
      return Response.json(
        {
          'success': false,
          'error': 'MISSING_PARAMETER',
          'message': 'Both id_image and face_image are required',
        },
        status: 400,
      );
    }

    // Step 1: Extract student ID from ID card
    final ocrService = OcrService();
    final ocrResult = await ocrService.extractTextFromId(idImage);

    if (!ocrResult['success']) {
      _cleanupFiles([idImage, faceImage, ...livenessImages]);
      return Response.json(
        {
          'success': false,
          'error': 'ID_NOT_DETECTED',
          'message': 'Could not extract student ID from image',
        },
        status: 400,
      );
    }

    // Step 2: Find valid student ID
    final db = StudentDatabase();
    final studentId = db.findValidStudentId(ocrResult['cleanedText']);

    if (studentId == null) {
      _cleanupFiles([idImage, faceImage, ...livenessImages]);
      return Response.json(
        {
          'success': false,
          'error': 'STUDENT_NOT_FOUND',
          'message': 'Student ID not found in database',
          'details': {'extractedText': ocrResult['rawText']},
        },
        status: 404,
      );
    }

    final student = db.getStudentById(studentId)!;

    // Step 3: Verify face
    final faceService = FaceRecognitionService();

    // Check liveness if multiple images provided
    double livenessScore = 0.8;
    if (livenessImages.isNotEmpty) {
      livenessScore = await faceService.checkLiveness([faceImage, ...livenessImages]);
      if (livenessScore < 0.5) {
        _cleanupFiles([idImage, faceImage, ...livenessImages]);
        return Response.json(
          {
            'success': false,
            'error': 'LIVENESS_FAILED',
            'message': 'Liveness check failed',
            'details': {'livenessScore': livenessScore},
          },
          status: 400,
        );
      }
    }

    // Verify face match
    if (student.faceEmbeddings.isEmpty) {
      // No registered face - auto-register for demo
      final embedding = await faceService.extractFaceEmbedding(faceImage);
      student.faceEmbeddings.add(embedding);
      await db.saveDatabase();
    }

    final verifyResult = await faceService.verifyFace(faceImage, student.faceEmbeddings);

    _cleanupFiles([idImage, faceImage, ...livenessImages]);

    if (!verifyResult['matched']) {
      return Response.json(
        {
          'success': false,
          'error': 'FACE_MISMATCH',
          'message': 'Face does not match registered student',
          'details': {
            'similarity': verifyResult['similarity'],
            'threshold': verifyResult['threshold'],
          },
        },
        status: 400,
      );
    }

    // Success
    final result = vr.VerificationResult(
      success: true,
      verified: true,
      student: vr.Student(
        id: student.id,
        displayId: student.displayId,
        name: student.name,
        department: student.department,
        year: student.year,
        email: student.email,
      ),
      similarity: verifyResult['similarity'],
      confidence: verifyResult['confidence'],
      livenessScore: livenessScore,
    );

    return Response.json(result.toJson());
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Verification failed: $e',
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
