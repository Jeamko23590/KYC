import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import '../../services/dataset_service.dart';
import '../../services/api_key_service.dart';

/// Store face images/video frames in dataset
Future<Response> storeDatasetHandler(Request request) async {
  try {
    // Check permission
    final apiKey = request.context['apiKey'] as String?;
    if (apiKey != null && !ApiKeyService().hasPermission(apiKey, 'register')) {
      return Response.json(
        {
          'success': false,
          'error': 'PERMISSION_DENIED',
          'message': 'API key does not have dataset storage permission',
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
    String? sessionId;
    String? label;
    final images = <File>[];
    final metadata = <String, dynamic>{};

    await for (final part in request.multipartFormData) {
      if (part.name == 'student_id') {
        studentId = await part.readString();
      } else if (part.name == 'session_id') {
        sessionId = await part.readString();
      } else if (part.name == 'label') {
        label = await part.readString();
      } else if (part.name == 'metadata') {
        // Parse metadata JSON string
        final metadataStr = await part.readString();
        // Simple parsing - in production use proper JSON parser
        metadata['raw'] = metadataStr;
      } else if (part.name == 'images' || part.name == 'frames') {
        final content = await part.readBytes();
        final tempFile = File('temp_dataset_${DateTime.now().millisecondsSinceEpoch}_${images.length}.jpg');
        await tempFile.writeAsBytes(content);
        images.add(tempFile);
      }
    }

    if (studentId == null || images.isEmpty) {
      _cleanupFiles(images);
      return Response.json(
        {
          'success': false,
          'error': 'MISSING_PARAMETER',
          'message': 'student_id and at least one image are required',
        },
        status: 400,
      );
    }

    final datasetService = DatasetService();

    // Store as video frames if multiple images
    if (images.length > 1) {
      final result = await datasetService.storeVideoFrames(
        images,
        studentId,
        sessionId: sessionId,
        metadata: metadata,
      );

      _cleanupFiles(images);

      if (result['success']) {
        return Response.json({
          'success': true,
          'type': 'video_frames',
          'studentId': studentId,
          'sessionId': result['sessionId'],
          'frameCount': result['frameCount'],
          'message': 'Video frames stored successfully',
        });
      } else {
        return Response.json(
          {
            'success': false,
            'error': 'STORAGE_FAILED',
            'message': result['error'],
          },
          status: 500,
        );
      }
    } else {
      // Store single image
      final result = await datasetService.storeFaceImage(
        images.first,
        studentId,
        label: label,
        metadata: metadata,
      );

      _cleanupFiles(images);

      if (result['success']) {
        return Response.json({
          'success': true,
          'type': 'single_image',
          'studentId': studentId,
          'filename': result['filename'],
          'path': result['path'],
          'message': 'Image stored successfully',
        });
      } else {
        return Response.json(
          {
            'success': false,
            'error': 'STORAGE_FAILED',
            'message': result['error'],
          },
          status: 500,
        );
      }
    }
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Dataset storage failed: $e',
      },
      status: 500,
    );
  }
}

/// Get dataset statistics
Response getDatasetStatsHandler(Request request) async {
  try {
    final datasetService = DatasetService();
    final stats = await datasetService.getDatasetStats();

    return Response.json({
      'success': true,
      'stats': stats,
    });
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Failed to get stats: $e',
      },
      status: 500,
    );
  }
}

/// Get student images
Response getStudentImagesHandler(Request request, String studentId) async {
  try {
    final datasetService = DatasetService();
    final images = await datasetService.getStudentImages(studentId);

    return Response.json({
      'success': true,
      'studentId': studentId,
      'imageCount': images.length,
      'images': images,
    });
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Failed to get images: $e',
      },
      status: 500,
    );
  }
}

/// Delete student dataset
Future<Response> deleteStudentDatasetHandler(Request request, String studentId) async {
  try {
    // Check permission
    final apiKey = request.context['apiKey'] as String?;
    if (apiKey != null && !ApiKeyService().hasPermission(apiKey, 'register')) {
      return Response.json(
        {
          'success': false,
          'error': 'PERMISSION_DENIED',
          'message': 'API key does not have delete permission',
        },
        status: 403,
      );
    }

    final datasetService = DatasetService();
    final success = await datasetService.deleteStudentDataset(studentId);

    if (success) {
      return Response.json({
        'success': true,
        'message': 'Dataset deleted successfully',
      });
    } else {
      return Response.json(
        {
          'success': false,
          'error': 'DELETE_FAILED',
          'message': 'Failed to delete dataset',
        },
        status: 500,
      );
    }
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Delete operation failed: $e',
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
