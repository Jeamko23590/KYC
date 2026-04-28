import 'dart:io';
import 'package:path/path.dart' as path;

/// Service for managing face image datasets
class DatasetService {
  static final DatasetService _instance = DatasetService._internal();
  factory DatasetService() => _instance;
  DatasetService._internal();

  final String _datasetPath = Platform.environment['DATASET_PATH'] ?? 'data/face_dataset';

  /// Store face image in dataset
  Future<Map<String, dynamic>> storeFaceImage(
    File imageFile,
    String studentId, {
    String? label,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Create student directory
      final studentDir = Directory(path.join(_datasetPath, studentId));
      if (!studentDir.existsSync()) {
        studentDir.createSync(recursive: true);
      }

      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final labelSuffix = label != null ? '_$label' : '';
      final filename = '${studentId}_${timestamp}${labelSuffix}.jpg';
      final destPath = path.join(studentDir.path, filename);

      // Copy image to dataset
      await imageFile.copy(destPath);

      // Store metadata if provided
      if (metadata != null) {
        final metadataPath = destPath.replaceAll('.jpg', '_metadata.json');
        final metadataFile = File(metadataPath);
        await metadataFile.writeAsString(
          _encodeMetadata({
            ...metadata,
            'studentId': studentId,
            'timestamp': DateTime.now().toIso8601String(),
            'imagePath': destPath,
          }),
        );
      }

      return {
        'success': true,
        'path': destPath,
        'filename': filename,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to store image: $e',
      };
    }
  }

  /// Store video frames for dataset
  Future<Map<String, dynamic>> storeVideoFrames(
    List<File> frames,
    String studentId, {
    String? sessionId,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final session = sessionId ?? DateTime.now().millisecondsSinceEpoch.toString();
      final sessionDir = Directory(path.join(_datasetPath, studentId, 'video_$session'));
      
      if (!sessionDir.existsSync()) {
        sessionDir.createSync(recursive: true);
      }

      final storedFrames = <String>[];

      for (var i = 0; i < frames.length; i++) {
        final frame = frames[i];
        final filename = 'frame_${i.toString().padLeft(4, '0')}.jpg';
        final destPath = path.join(sessionDir.path, filename);
        
        await frame.copy(destPath);
        storedFrames.add(destPath);
      }

      // Store session metadata
      if (metadata != null) {
        final metadataPath = path.join(sessionDir.path, 'session_metadata.json');
        final metadataFile = File(metadataPath);
        await metadataFile.writeAsString(
          _encodeMetadata({
            ...metadata,
            'studentId': studentId,
            'sessionId': session,
            'frameCount': frames.length,
            'timestamp': DateTime.now().toIso8601String(),
          }),
        );
      }

      return {
        'success': true,
        'sessionId': session,
        'frameCount': frames.length,
        'paths': storedFrames,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to store video frames: $e',
      };
    }
  }

  /// Get all images for a student
  Future<List<String>> getStudentImages(String studentId) async {
    final studentDir = Directory(path.join(_datasetPath, studentId));
    
    if (!studentDir.existsSync()) {
      return [];
    }

    final images = <String>[];
    await for (final entity in studentDir.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('.jpg')) {
        images.add(entity.path);
      }
    }

    return images;
  }

  /// Delete student dataset
  Future<bool> deleteStudentDataset(String studentId) async {
    try {
      final studentDir = Directory(path.join(_datasetPath, studentId));
      
      if (studentDir.existsSync()) {
        await studentDir.delete(recursive: true);
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get dataset statistics
  Future<Map<String, dynamic>> getDatasetStats() async {
    final datasetDir = Directory(_datasetPath);
    
    if (!datasetDir.existsSync()) {
      return {
        'totalStudents': 0,
        'totalImages': 0,
        'totalSize': 0,
      };
    }

    var totalStudents = 0;
    var totalImages = 0;
    var totalSize = 0;

    await for (final entity in datasetDir.list()) {
      if (entity is Directory) {
        totalStudents++;
        
        await for (final file in entity.list(recursive: true)) {
          if (file is File && file.path.endsWith('.jpg')) {
            totalImages++;
            totalSize += await file.length();
          }
        }
      }
    }

    return {
      'totalStudents': totalStudents,
      'totalImages': totalImages,
      'totalSize': totalSize,
      'totalSizeMB': (totalSize / (1024 * 1024)).toStringAsFixed(2),
    };
  }

  String _encodeMetadata(Map<String, dynamic> metadata) {
    // Simple JSON encoding
    final buffer = StringBuffer();
    buffer.write('{');
    
    var first = true;
    metadata.forEach((key, value) {
      if (!first) buffer.write(',');
      buffer.write('"$key":');
      
      if (value is String) {
        buffer.write('"$value"');
      } else if (value is num || value is bool) {
        buffer.write(value);
      } else {
        buffer.write('"$value"');
      }
      
      first = false;
    });
    
    buffer.write('}');
    return buffer.toString();
  }
}
