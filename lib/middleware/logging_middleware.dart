import 'package:shelf/shelf.dart';

Middleware loggingMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      final startTime = DateTime.now();
      final response = await innerHandler(request);
      final duration = DateTime.now().difference(startTime);

      final logLevel = response.statusCode >= 400 ? '❌' : '✅';
      print(
        '$logLevel ${request.method} ${request.url.path} - ${response.statusCode} (${duration.inMilliseconds}ms)',
      );

      return response;
    };
  };
}
