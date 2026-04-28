import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'handlers/health_handler.dart';
import 'handlers/verify_handler.dart';
import 'handlers/scan_id_handler.dart';
import 'handlers/verify_face_handler.dart';
import 'handlers/register_handler.dart';
import 'handlers/student_handler.dart';
import 'handlers/analyze_id_handler.dart';
import 'handlers/dataset_handler.dart';

Router createRouter() {
  final router = Router();

  // Health check
  router.get('/health', healthHandler);
  router.get('/', (Request request) {
    return Response.ok('Face Recognition API v1.0.0 - Use /health for status check');
  });

  // API v1 endpoints
  router.post('/api/v1/verify', verifyHandler);
  router.post('/api/v1/scan-id', scanIdHandler);
  router.post('/api/v1/verify-face', verifyFaceHandler);
  router.post('/api/v1/register', registerHandler);
  router.post('/api/v1/analyze-id', analyzeIdHandler);
  router.get('/api/v1/student/<studentId>', studentHandler);
  
  // Dataset management endpoints
  router.post('/api/v1/dataset/store', storeDatasetHandler);
  router.get('/api/v1/dataset/stats', getDatasetStatsHandler);
  router.get('/api/v1/dataset/student/<studentId>', getStudentImagesHandler);
  router.delete('/api/v1/dataset/student/<studentId>', deleteStudentDatasetHandler);

  // 404 handler
  router.all('/<ignored|.*>', (Request request) {
    return Response.json(
      {
        'success': false,
        'error': 'NOT_FOUND',
        'message': 'Endpoint not found',
      },
      status: 404,
    );
  });

  return router;
}
