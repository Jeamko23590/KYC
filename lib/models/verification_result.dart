class VerificationResult {
  final bool success;
  final bool verified;
  final Student? student;
  final double? similarity;
  final double? confidence;
  final double? livenessScore;
  final DateTime timestamp;
  final String? error;
  final String? message;
  final Map<String, dynamic>? details;

  VerificationResult({
    required this.success,
    this.verified = false,
    this.student,
    this.similarity,
    this.confidence,
    this.livenessScore,
    DateTime? timestamp,
    this.error,
    this.message,
    this.details,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'success': success,
      'timestamp': timestamp.toIso8601String(),
    };

    if (success) {
      json['verified'] = verified;
      if (student != null) {
        json['student'] = {
          'id': student!.id,
          'displayId': student!.displayId,
          'name': student!.name,
          'department': student!.department,
          'year': student!.year,
          'email': student!.email,
        };
      }
      if (similarity != null || confidence != null || livenessScore != null) {
        json['verification'] = {
          if (similarity != null) 'similarity': similarity,
          if (confidence != null) 'confidence': confidence,
          if (livenessScore != null) 'livenessScore': livenessScore,
          'timestamp': timestamp.toIso8601String(),
        };
      }
    } else {
      if (error != null) json['error'] = error;
      if (message != null) json['message'] = message;
      if (details != null) json['details'] = details;
    }

    return json;
  }
}

class Student {
  final String id;
  final String displayId;
  final String name;
  final String department;
  final String year;
  final String email;

  Student({
    required this.id,
    required this.displayId,
    required this.name,
    required this.department,
    required this.year,
    required this.email,
  });
}
