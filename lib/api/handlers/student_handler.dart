import 'package:shelf/shelf.dart';
import '../../services/student_database.dart';

Response studentHandler(Request request, String studentId) {
  try {
    final db = StudentDatabase();
    final student = db.getStudentById(studentId);

    if (student == null) {
      return Response.json(
        {
          'success': false,
          'error': 'STUDENT_NOT_FOUND',
          'message': 'Student not found in database',
        },
        status: 404,
      );
    }

    return Response.json({
      'success': true,
      'student': {
        'id': student.id,
        'displayId': student.displayId,
        'name': student.name,
        'department': student.department,
        'year': student.year,
        'email': student.email,
        'registeredAt': student.createdAt?.toIso8601String(),
        'hasFaceData': student.faceEmbeddings.isNotEmpty,
      },
    });
  } catch (e) {
    return Response.json(
      {
        'success': false,
        'error': 'INTERNAL_ERROR',
        'message': 'Failed to retrieve student: $e',
      },
      status: 500,
    );
  }
}
