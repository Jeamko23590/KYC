import 'package:shelf/shelf.dart';
import '../services/api_key_service.dart';

Middleware authMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      // Skip auth for health check and docs
      if (request.url.path == 'health' || request.url.path == 'docs' || request.url.path == '') {
        return innerHandler(request);
      }

      // Check for API key in header
      final apiKey = request.headers['x-api-key'];

      if (apiKey == null || apiKey.isEmpty) {
        return Response.json(
          {
            'success': false,
            'error': 'INVALID_API_KEY',
            'message': 'API key is required. Provide it in X-API-Key header.',
          },
          status: 401,
        );
      }

      // Validate API key
      final apiKeyService = ApiKeyService();
      if (!apiKeyService.isValidKey(apiKey)) {
        return Response.json(
          {
            'success': false,
            'error': 'INVALID_API_KEY',
            'message': 'Invalid API key provided.',
          },
          status: 401,
        );
      }

      // Add API key to request context
      final updatedRequest = request.change(context: {'apiKey': apiKey});
      return innerHandler(updatedRequest);
    };
  };
}
