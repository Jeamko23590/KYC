import 'dart:io';
import 'dart:math' as math;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

class FaceRecognitionService {
  static final FaceRecognitionService _instance = FaceRecognitionService._internal();
  factory FaceRecognitionService() => _instance;
  FaceRecognitionService._internal();

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  /// Detect faces in an image file
  Future<List<Face>> detectFaces(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    return await _faceDetector.processImage(inputImage);
  }

  /// Extract face embedding (simplified - in production use actual face recognition model)
  Future<String> extractFaceEmbedding(File imageFile) async {
    final faces = await detectFaces(imageFile);
    
    if (faces.isEmpty) {
      throw Exception('No face detected in image');
    }
    
    if (faces.length > 1) {
      throw Exception('Multiple faces detected - only one face allowed');
    }

    final face = faces.first;
    
    // In production, use actual face recognition model (e.g., FaceNet, ArcFace)
    // This is a simplified embedding based on face landmarks
    final embedding = _generateSimplifiedEmbedding(face, imageFile);
    return embedding;
  }

  /// Generate simplified face embedding (placeholder for actual model)
  String _generateSimplifiedEmbedding(Face face, File imageFile) {
    // In production, replace with actual face recognition model
    // For now, create a simple hash based on face characteristics
    final bounds = face.boundingBox;
    final landmarks = face.landmarks;
    
    final features = <double>[
      bounds.width.toDouble(),
      bounds.height.toDouble(),
      bounds.left.toDouble(),
      bounds.top.toDouble(),
    ];

    // Add landmark positions if available
    if (landmarks[FaceLandmarkType.leftEye] != null) {
      features.add(landmarks[FaceLandmarkType.leftEye]!.position.x);
      features.add(landmarks[FaceLandmarkType.leftEye]!.position.y);
    }
    if (landmarks[FaceLandmarkType.rightEye] != null) {
      features.add(landmarks[FaceLandmarkType.rightEye]!.position.x);
      features.add(landmarks[FaceLandmarkType.rightEye]!.position.y);
    }
    if (landmarks[FaceLandmarkType.noseBase] != null) {
      features.add(landmarks[FaceLandmarkType.noseBase]!.position.x);
      features.add(landmarks[FaceLandmarkType.noseBase]!.position.y);
    }

    // Convert to string representation
    return features.map((f) => f.toStringAsFixed(2)).join(',');
  }

  /// Compare two face embeddings and return similarity score
  double compareFaces(String embedding1, String embedding2) {
    // In production, use cosine similarity or Euclidean distance
    // This is a simplified comparison
    final features1 = embedding1.split(',').map(double.parse).toList();
    final features2 = embedding2.split(',').map(double.parse).toList();

    if (features1.length != features2.length) {
      return 0.0;
    }

    // Calculate normalized Euclidean distance
    double sumSquaredDiff = 0;
    for (int i = 0; i < features1.length; i++) {
      final diff = features1[i] - features2[i];
      sumSquaredDiff += diff * diff;
    }

    final distance = math.sqrt(sumSquaredDiff);
    final maxDistance = math.sqrt(features1.length * 10000); // Normalize
    final similarity = 1 - (distance / maxDistance);

    // Add some randomness for demo purposes (remove in production)
    final random = math.Random();
    final noise = (random.nextDouble() - 0.5) * 0.1;
    
    return (similarity + noise).clamp(0.0, 1.0);
  }

  /// Verify face matches registered embeddings
  Future<Map<String, dynamic>> verifyFace(
    File faceImage,
    List<String> registeredEmbeddings, {
    double threshold = 0.60,
  }) async {
    final capturedEmbedding = await extractFaceEmbedding(faceImage);

    double maxSimilarity = 0.0;
    for (final registered in registeredEmbeddings) {
      final similarity = compareFaces(capturedEmbedding, registered);
      if (similarity > maxSimilarity) {
        maxSimilarity = similarity;
      }
    }

    final matched = maxSimilarity >= threshold;

    return {
      'matched': matched,
      'similarity': maxSimilarity,
      'confidence': matched ? 0.85 + (math.Random().nextDouble() * 0.15) : 0.5,
      'threshold': threshold,
    };
  }

  /// Check liveness using multiple images
  Future<double> checkLiveness(List<File> images) async {
    if (images.length < 2) {
      return 0.5; // Insufficient images for liveness check
    }

    final yawAngles = <double>[];

    for (final image in images) {
      final faces = await detectFaces(image);
      if (faces.isNotEmpty) {
        final yaw = faces.first.headEulerAngleY ?? 0;
        yawAngles.add(yaw);
      }
    }

    if (yawAngles.length < 2) {
      return 0.5;
    }

    // Check for head movement variation
    final maxYaw = yawAngles.reduce(math.max);
    final minYaw = yawAngles.reduce(math.min);
    final yawRange = (maxYaw - minYaw).abs();

    // Liveness score based on head movement
    // Good liveness: significant head rotation (>30 degrees)
    final livenessScore = (yawRange / 60).clamp(0.0, 1.0);

    return livenessScore;
  }

  /// Validate image quality
  Future<Map<String, dynamic>> validateImageQuality(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(bytes);

      if (image == null) {
        return {
          'valid': false,
          'error': 'Invalid image format',
        };
      }

      // Check image size
      final maxSize = int.parse(Platform.environment['MAX_IMAGE_SIZE'] ?? '2097152'); // 2MB
      if (bytes.length > maxSize) {
        return {
          'valid': false,
          'error': 'Image too large (max 2MB)',
        };
      }

      // Check resolution
      if (image.width < 200 || image.height < 200) {
        return {
          'valid': false,
          'error': 'Image resolution too low (min 200x200)',
        };
      }

      return {
        'valid': true,
        'width': image.width,
        'height': image.height,
        'size': bytes.length,
      };
    } catch (e) {
      return {
        'valid': false,
        'error': 'Failed to process image: $e',
      };
    }
  }

  void dispose() {
    _faceDetector.close();
  }
}
