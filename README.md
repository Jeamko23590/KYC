# Face Recognition & ID Matching API

A standalone REST API for facial recognition and ID card verification with API key authentication.

## Features

- **ID Card OCR**: Extract student ID from ID card images using ML Kit Text Recognition
- **Face Detection**: Detect faces in images using ML Kit Face Detection
- **Liveness Detection**: Verify face liveness through head movement analysis
- **Face Matching**: Compare captured face with registered face images
- **API Key Authentication**: Secure endpoints with API key validation
- **Student Database**: Manage registered students with face embeddings

## Technology Stack

- **Framework**: Dart Shelf (HTTP server)
- **ML**: Google ML Kit (Face Detection & Text Recognition)
- **Image Processing**: Dart Image library
- **Authentication**: API Key based

## Installation

### Prerequisites

- Dart SDK 3.7.2 or higher
- Python with `uv` (for ML Kit dependencies)

### Setup

1. Clone the repository:
```bash
cd face_recognition_api
```

2. Install dependencies:
```bash
dart pub get
```

3. Configure API keys (see Configuration section)

4. Run the server:
```bash
dart run bin/server.dart
```

The API will start on `http://localhost:8080`

## Configuration

### API Keys

API keys are stored in `config/api_keys.json`:

```json
{
  "keys": [
    {
      "key": "your-api-key-here",
      "name": "Production System",
      "permissions": ["verify", "register"],
      "createdAt": "2026-04-10T00:00:00.000Z",
      "active": true
    }
  ]
}
```

### Generate New API Key

Run the key generator:
```bash
dart run bin/generate_api_key.dart --name "My System" --permissions verify,register
```

## API Endpoints

### 1. Health Check

```http
GET /health
```

**Response:**
```json
{
  "status": "ok",
  "version": "1.0.0",
  "timestamp": "2026-04-10T12:00:00.000Z"
}
```

### 2. Verify Student (Complete Flow)

Performs ID scanning and face verification in one request.

```http
POST /api/v1/verify
Content-Type: multipart/form-data
X-API-Key: your-api-key-here

Form Data:
- id_image: File (ID card image)
- face_image: File (Face photo)
- liveness_images: File[] (Optional: multiple face images for liveness check)
```

**Response (Success):**
```json
{
  "success": true,
  "verified": true,
  "student": {
    "id": "2643552",
    "displayId": "26-4-3552",
    "name": "Test",
    "department": "AI",
    "year": "2026",
    "email": "Test@c8nnect.com"
  },
  "verification": {
    "similarity": 0.87,
    "confidence": 0.92,
    "livenessScore": 0.95,
    "timestamp": "2026-04-10T12:00:00.000Z"
  }
}
```

**Response (Failed):**
```json
{
  "success": false,
  "error": "FACE_MISMATCH",
  "message": "Face does not match registered student",
  "details": {
    "similarity": 0.45,
    "threshold": 0.60
  }
}
```

### 3. Scan ID Card

Extract student ID from ID card image.

```http
POST /api/v1/scan-id
Content-Type: multipart/form-data
X-API-Key: your-api-key-here

Form Data:
- image: File (ID card image)
```

**Response:**
```json
{
  "success": true,
  "studentId": "2643552",
  "displayId": "26-4-3552",
  "rawText": "26-4-3552\nStudent ID\nTest University",
  "confidence": 0.95
}
```

### 4. Verify Face

Verify face against registered student.

```http
POST /api/v1/verify-face
Content-Type: multipart/form-data
X-API-Key: your-api-key-here

Form Data:
- student_id: String (Student ID)
- image: File (Face photo)
- liveness_images: File[] (Optional: for liveness check)
```

**Response:**
```json
{
  "success": true,
  "matched": true,
  "similarity": 0.87,
  "confidence": 0.92,
  "livenessScore": 0.95,
  "student": {
    "id": "2643552",
    "name": "Test"
  }
}
```

### 5. Register Student

Register a new student with face images.

```http
POST /api/v1/register
Content-Type: multipart/form-data
X-API-Key: your-api-key-here

Form Data:
- student_id: String
- name: String
- department: String
- year: String
- email: String
- face_images: File[] (1-5 face photos)
```

**Response:**
```json
{
  "success": true,
  "student": {
    "id": "2643552",
    "displayId": "26-4-3552",
    "name": "Test",
    "department": "AI",
    "year": "2026",
    "email": "Test@c8nnect.com",
    "faceImagesCount": 3
  }
}
```

### 6. Get Student Info

Retrieve student information.

```http
GET /api/v1/student/{student_id}
X-API-Key: your-api-key-here
```

**Response:**
```json
{
  "success": true,
  "student": {
    "id": "2643552",
    "displayId": "26-4-3552",
    "name": "Test",
    "department": "AI",
    "year": "2026",
    "email": "Test@c8nnect.com",
    "registeredAt": "2026-04-10T12:00:00.000Z"
  }
}
```

## Error Codes

| Code | Description |
|------|-------------|
| `INVALID_API_KEY` | API key is missing or invalid |
| `STUDENT_NOT_FOUND` | Student ID not found in database |
| `ID_NOT_DETECTED` | Could not extract student ID from image |
| `FACE_NOT_DETECTED` | No face detected in image |
| `MULTIPLE_FACES` | Multiple faces detected (only one allowed) |
| `FACE_MISMATCH` | Face does not match registered student |
| `LIVENESS_FAILED` | Liveness check failed |
| `INVALID_IMAGE` | Image format not supported or corrupted |
| `MISSING_PARAMETER` | Required parameter missing |
| `PERMISSION_DENIED` | API key lacks required permission |

## Integration Examples

### Python

```python
import requests

API_URL = "http://localhost:8080/api/v1"
API_KEY = "your-api-key-here"

# Verify student
with open("id_card.jpg", "rb") as id_img, open("face.jpg", "rb") as face_img:
    response = requests.post(
        f"{API_URL}/verify",
        headers={"X-API-Key": API_KEY},
        files={
            "id_image": id_img,
            "face_image": face_img
        }
    )
    result = response.json()
    print(result)
```

### Node.js

```javascript
const FormData = require('form-data');
const fs = require('fs');
const axios = require('axios');

const API_URL = 'http://localhost:8080/api/v1';
const API_KEY = 'your-api-key-here';

async function verifyStudent() {
  const form = new FormData();
  form.append('id_image', fs.createReadStream('id_card.jpg'));
  form.append('face_image', fs.createReadStream('face.jpg'));

  const response = await axios.post(`${API_URL}/verify`, form, {
    headers: {
      ...form.getHeaders(),
      'X-API-Key': API_KEY
    }
  });

  console.log(response.data);
}

verifyStudent();
```

### cURL

```bash
curl -X POST http://localhost:8080/api/v1/verify \
  -H "X-API-Key: your-api-key-here" \
  -F "id_image=@id_card.jpg" \
  -F "face_image=@face.jpg"
```

### PHP

```php
<?php
$apiUrl = 'http://localhost:8080/api/v1/verify';
$apiKey = 'your-api-key-here';

$ch = curl_init();
curl_setopt($ch, CURLOPT_URL, $apiUrl);
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_HTTPHEADER, [
    'X-API-Key: ' . $apiKey
]);
curl_setopt($ch, CURLOPT_POSTFIELDS, [
    'id_image' => new CURLFile('id_card.jpg'),
    'face_image' => new CURLFile('face.jpg')
]);
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);

$response = curl_exec($ch);
$result = json_decode($response, true);
print_r($result);
curl_close($ch);
?>
```

## Security Best Practices

1. **HTTPS Only**: Always use HTTPS in production
2. **API Key Rotation**: Rotate API keys regularly
3. **Rate Limiting**: Implement rate limiting per API key
4. **IP Whitelisting**: Restrict API access to known IPs
5. **Audit Logging**: Log all verification attempts
6. **Image Validation**: Validate image formats and sizes
7. **Secure Storage**: Store face embeddings securely, never raw images

## Performance Considerations

- **Image Size**: Recommended max 2MB per image
- **Concurrent Requests**: Server handles up to 10 concurrent requests
- **Response Time**: Average 500-1500ms per verification
- **Face Detection**: ~200-400ms
- **Text Recognition**: ~300-600ms
- **Face Matching**: ~100-200ms

## Deployment

### Docker

```dockerfile
FROM dart:3.7.2

WORKDIR /app
COPY . .
RUN dart pub get
EXPOSE 8080
CMD ["dart", "run", "bin/server.dart"]
```

Build and run:
```bash
docker build -t face-recognition-api .
docker run -p 8080:8080 face-recognition-api
```

### Environment Variables

```bash
PORT=8080
API_KEYS_PATH=config/api_keys.json
STUDENT_DB_PATH=data/students.json
LOG_LEVEL=info
MAX_IMAGE_SIZE=2097152
FACE_MATCH_THRESHOLD=0.60
```

## Troubleshooting

### Camera/ML Kit Issues
- Ensure ML Kit dependencies are installed
- Check camera permissions in deployment environment

### Performance Issues
- Reduce image resolution before sending
- Use batch processing for multiple verifications
- Consider caching face embeddings

### API Key Issues
- Verify API key is active in config
- Check API key has required permissions
- Ensure X-API-Key header is set correctly

## License

MIT License - See LICENSE file for details

## Support

For issues and questions, please open an issue on GitHub or contact support.
