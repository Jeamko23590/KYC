import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../services/face_recognition_service.dart';
import '../../services/student_database.dart';

Future<Response> verifyFaceHandler(Request request) async {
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

    String? studentId;
    File? faceImage;
    final livenessImages = <File>[];

    await for (final part in request.multipartFormData) {
      if (part.name == 'student_id') {
        studentId = await part.readString();
      } else if (part.name == 'image') {
        final content = await part.readBytes();
        faceImage = File('temp_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await faceImage.writeAsBytes(content);
      } else if (part.name == 'liveness_images') {
        final content = await part.readBytes();
        final tempFile = File('temp_liveness_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await tempFile.writeAsBytes(content);
        livenessImages.add(tempFile);
      }
    }

    if (studentId == null || faceImage == null) {
      _cleanupFiles([if (faceImage != null) faceImage, ...livenessImages]);
      return Response.json(
        {
          'success': false,
          'error': 'MISSING_PARAMETER',
          'message': 'student_id and image are required',
        },
        status: 400,
      );
    }

    final db = StudentDatabase();
    final student = db.getStudentById(studentId);

    if (student == null) {
      _cleanupFiles([faceImage, ...livenessImages]);
      return Response.json(
        {
          'success': false,
          'error': 'STUDENT_NOT_FOUND',
          'message': 'Student not found in database',
        },
        status: 404,
      );
    }

    final faceService = FaceRecognitionService();

    // Check liveness
    double livenessScore = 0.8;
    if (livenessImages.isNotEmpty) {
      livenessScore = await faceService.checkLiveness([faceImage, ...livenessImages]);
    }

    // Verify face
    if (student.faceEmbeddings.isEmpty) {
      _cleanupFiles([faceImage, ...livenessImages]);
      return Response.json(
        {
          'success': false,
          'error': 'NO_REGISTERED_FACE',
          'message': 'Student has no registered face images',
        },
        status: 400,
      );
    }

    final verifyResult = await faceService.verifyFace(faceImage, student.faceEmbeddings);

    _cleanupFiles([faceImage, ...livenessImages]);

    return Response.json({
      'success': true,
      'matched': verifyResult['matched'],
      'similarity': verifyResult['similarity'],
      'confidence': verifyResult['confidence'],
      'livenessScore': livenessScore,
      'student': {
        'id': student.id,
        'name': student.name,
      },
    });
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Face verification failed: $e',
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
