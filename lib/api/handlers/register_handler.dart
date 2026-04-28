import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../services/face_recognition_service.dart';
import '../../services/student_database.dart';
import '../../services/api_key_service.dart';
import '../../models/student.dart';

Future<Response> registerHandler(Request request) async {
  try {
    // Check permission
    final apiKey = request.context['apiKey'] as String?;
    if (apiKey != null && !ApiKeyService().hasPermission(apiKey, 'register')) {
      return Response.json(
        {
          'success': false,
          'error': 'PERMISSION_DENIED',
          'message': 'API key does not have register permission',
        },
        status: 403,
      );
    }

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
    String? name;
    String? department;
    String? year;
    String? email;
    final faceImages = <File>[];

    await for (final part in request.multipartFormData) {
      if (part.name == 'student_id') {
        studentId = await part.readString();
      } else if (part.name == 'name') {
        name = await part.readString();
      } else if (part.name == 'department') {
        department = await part.readString();
      } else if (part.name == 'year') {
        year = await part.readString();
      } else if (part.name == 'email') {
        email = await part.readString();
      } else if (part.name == 'face_images') {
        final content = await part.readBytes();
        final tempFile = File('temp_face_${DateTime.now().millisecondsSinceEpoch}_${faceImages.length}.jpg');
        await tempFile.writeAsBytes(content);
        faceImages.add(tempFile);
      }
    }

    if (studentId == null || name == null || department == null || year == null || email == null) {
      _cleanupFiles(faceImages);
      return Response.json(
        {
          'success': false,
          'error': 'MISSING_PARAMETER',
          'message': 'student_id, name, department, year, and email are required',
        },
        status: 400,
      );
    }

    if (faceImages.isEmpty) {
      return Response.json(
        {
          'success': false,
          'error': 'MISSING_PARAMETER',
          'message': 'At least one face image is required',
        },
        status: 400,
      );
    }

    // Extract face embeddings
    final faceService = FaceRecognitionService();
    final embeddings = <String>[];

    for (final faceImage in faceImages) {
      try {
        final embedding = await faceService.extractFaceEmbedding(faceImage);
        embeddings.add(embedding);
      } catch (e) {
        _cleanupFiles(faceImages);
        return Response.json(
          {
            'success': false,
            'error': 'FACE_EXTRACTION_FAILED',
            'message': 'Failed to extract face from image: $e',
          },
          status: 400,
        );
      }
    }

    _cleanupFiles(faceImages);

    // Create student
    final canonicalId = studentId.replaceAll(RegExp(r'\D'), '');
    final displayId = _formatStudentId(canonicalId);

    final student = Student(
      id: canonicalId,
      displayId: displayId,
      name: name,
      department: department,
      year: year,
      email: email,
      faceEmbeddings: embeddings,
      createdAt: DateTime.now(),
    );

    // Save to database
    final db = StudentDatabase();
    await db.registerStudent(student);

    return Response.json({
      'success': true,
      'student': {
        'id': student.id,
        'displayId': student.displayId,
        'name': student.name,
        'department': student.department,
        'year': student.year,
        'email': student.email,
        'faceImagesCount': embeddings.length,
      },
    });
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Registration failed: $e',
      },
      status: 500,
    );
  }
}

String _formatStudentId(String id) {
  if (id.length == 7) {
    return '${id.substring(0, 2)}-${id.substring(2, 3)}-${id.substring(3)}';
  }
  return id;
}

void _cleanupFiles(List<File> files) {
  for (final file in files) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {}
  }
}
