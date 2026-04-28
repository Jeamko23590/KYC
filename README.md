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

### 7. Analyze ID Card (Full OCR + Photo Extraction + Face Comparison)

Extract ALL text details from ID card, extract the photo, and optionally compare with live face.

```http
POST /api/v1/analyze-id
Content-Type: multipart/form-data
X-API-Key: your-api-key-here

Form Data:
- id_card: File (ID card image)
- live_face: File (Optional: Live face photo to compare with ID photo)
```

**Response (Without Face Comparison):**
```json
{
  "success": true,
  "idCard": {
    "rawText": "STUDENT ID CARD\n26-4-3552\nName: John Doe\nDepartment: Computer Science\nYear: 2026\nDOB: 01/15/2004\nEmail: john@university.edu",
    "parsedData": {
      "studentId": "2643552",
      "name": "John Doe",
      "department": "Computer Science",
      "year": "2026",
      "dateOfBirth": "01/15/2004",
      "email": "john@university.edu"
    },
    "allLines": [
      {
        "text": "STUDENT ID CARD",
        "bounds": {"left": 120, "top": 50, "width": 200, "height": 30}
      },
      {
        "text": "26-4-3552",
        "bounds": {"left": 150, "top": 100, "width": 120, "height": 25}
      }
    ],
    "confidence": 0.92,
    "photoExtracted": true,
    "photoBounds": {
      "x": 50,
      "y": 80,
      "width": 120,
      "height": 150
    }
  }
}
```

**Response (With Face Comparison):**
```json
{
  "success": true,
  "idCard": {
    "rawText": "...",
    "parsedData": {
      "studentId": "2643552",
      "name": "John Doe",
      "department": "Computer Science",
      "year": "2026",
      "dateOfBirth": "01/15/2004",
      "email": "john@university.edu"
    },
    "confidence": 0.92,
    "photoExtracted": true
  },
  "faceComparison": {
    "matched": true,
    "similarity": 0.87,
    "confidence": 0.93,
    "threshold": 0.60,
    "message": "Live face matches ID card photo"
  }
}
```

**Response (Face Mismatch):**
```json
{
  "success": true,
  "idCard": {
    "rawText": "...",
    "parsedData": {...},
    "photoExtracted": true
  },
  "faceComparison": {
    "matched": false,
    "similarity": 0.42,
    "confidence": 0.50,
    "threshold": 0.60,
    "message": "Live face does not match ID card photo"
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

### Analyze ID Card (Full OCR + Face Comparison)

#### Python

```python
import requests

API_URL = "http://localhost:8080/api/v1"
API_KEY = "your-api-key-here"

# Analyze ID card only (extract all text and photo)
with open("id_card.jpg", "rb") as id_img:
    response = requests.post(
        f"{API_URL}/analyze-id",
        headers={"X-API-Key": API_KEY},
        files={"id_card": id_img}
    )
    result = response.json()
    
    if result['success']:
        parsed = result['idCard']['parsedData']
        print(f"Student ID: {parsed.get('studentId')}")
        print(f"Name: {parsed.get('name')}")
        print(f"Department: {parsed.get('department')}")
        print(f"Year: {parsed.get('year')}")
        print(f"DOB: {parsed.get('dateOfBirth')}")
        print(f"Email: {parsed.get('email')}")
        
        if result['idCard']['photoExtracted']:
            print("✅ ID photo extracted successfully")

# Analyze ID card AND compare with live face
with open("id_card.jpg", "rb") as id_img, \
     open("live_face.jpg", "rb") as face_img:
    
    response = requests.post(
        f"{API_URL}/analyze-id",
        headers={"X-API-Key": API_KEY},
        files={
            "id_card": id_img,
            "live_face": face_img
        }
    )
    result = response.json()
    
    if result['success']:
        # Show parsed data
        parsed = result['idCard']['parsedData']
        print(f"\n📋 ID Card Data:")
        print(f"   Name: {parsed.get('name')}")
        print(f"   Student ID: {parsed.get('studentId')}")
        
        # Show face comparison
        if 'faceComparison' in result:
            comparison = result['faceComparison']
            if comparison['matched']:
                print(f"\n✅ Face Match!")
                print(f"   Similarity: {comparison['similarity']:.2%}")
                print(f"   {comparison['message']}")
            else:
                print(f"\n❌ Face Mismatch!")
                print(f"   Similarity: {comparison['similarity']:.2%}")
                print(f"   {comparison['message']}")
```

#### Node.js

```javascript
const FormData = require('form-data');
const fs = require('fs');
const axios = require('axios');

const API_URL = 'http://localhost:8080/api/v1';
const API_KEY = 'your-api-key-here';

// Analyze ID card only
async function analyzeIdCard(idCardPath) {
  const form = new FormData();
  form.append('id_card', fs.createReadStream(idCardPath));

  const response = await axios.post(`${API_URL}/analyze-id`, form, {
    headers: {
      ...form.getHeaders(),
      'X-API-Key': API_KEY
    }
  });

  const result = response.data;
  
  if (result.success) {
    const parsed = result.idCard.parsedData;
    console.log('Student ID:', parsed.studentId);
    console.log('Name:', parsed.name);
    console.log('Department:', parsed.department);
    console.log('Year:', parsed.year);
    console.log('DOB:', parsed.dateOfBirth);
    console.log('Email:', parsed.email);
    
    if (result.idCard.photoExtracted) {
      console.log('✅ ID photo extracted successfully');
    }
  }
}

// Analyze ID card AND compare with live face
async function analyzeIdWithFaceComparison(idCardPath, liveFacePath) {
  const form = new FormData();
  form.append('id_card', fs.createReadStream(idCardPath));
  form.append('live_face', fs.createReadStream(liveFacePath));

  const response = await axios.post(`${API_URL}/analyze-id`, form, {
    headers: {
      ...form.getHeaders(),
      'X-API-Key': API_KEY
    }
  });

  const result = response.data;
  
  if (result.success) {
    // Show parsed data
    const parsed = result.idCard.parsedData;
    console.log('\n📋 ID Card Data:');
    console.log('   Name:', parsed.name);
    console.log('   Student ID:', parsed.studentId);
    
    // Show face comparison
    if (result.faceComparison) {
      const comparison = result.faceComparison;
      if (comparison.matched) {
        console.log('\n✅ Face Match!');
        console.log(`   Similarity: ${(comparison.similarity * 100).toFixed(1)}%`);
        console.log(`   ${comparison.message}`);
      } else {
        console.log('\n❌ Face Mismatch!');
        console.log(`   Similarity: ${(comparison.similarity * 100).toFixed(1)}%`);
        console.log(`   ${comparison.message}`);
      }
    }
  }
}

// Usage
analyzeIdCard('id_card.jpg');
analyzeIdWithFaceComparison('id_card.jpg', 'live_face.jpg');
```

#### cURL

```bash
# Analyze ID card only
curl -X POST http://localhost:8080/api/v1/analyze-id \
  -H "X-API-Key: your-api-key-here" \
  -F "id_card=@id_card.jpg"

# Analyze ID card and compare with live face
curl -X POST http://localhost:8080/api/v1/analyze-id \
  -H "X-API-Key: your-api-key-here" \
  -F "id_card=@id_card.jpg" \
  -F "live_face=@live_face.jpg"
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
