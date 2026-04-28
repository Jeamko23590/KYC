import 'package:shelf/shelf.dart';

Response healthHandler(Request request) {
  return Response.json({
    'status': 'ok',
    'version': '1.0.0',
    'timestamp': DateTime.now().toIso8601String(),
    'service': 'Face Recognition API',
  });
}
