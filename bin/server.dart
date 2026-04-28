import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import '../lib/api/router.dart';
import '../lib/middleware/auth_middleware.dart';
import '../lib/middleware/cors_middleware.dart';
import '../lib/middleware/logging_middleware.dart';
import '../lib/services/api_key_service.dart';

void main() async {
  // Load API keys
  await ApiKeyService().loadKeys();
  
  // Create router
  final router = createRouter();
  
  // Build middleware pipeline
  final handler = Pipeline()
      .addMiddleware(loggingMiddleware())
      .addMiddleware(corsMiddleware())
      .addMiddleware(authMiddleware())
      .addHandler(router.call);
  
  // Get port from environment or use default
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
  
  print('🚀 Face Recognition API Server running on http://${server.address.host}:${server.port}');
  print('📝 API Documentation: http://${server.address.host}:${server.port}/docs');
  print('💚 Health Check: http://${server.address.host}:${server.port}/health');
}
