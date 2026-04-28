# Quick Start Guide

Get the Face Recognition API running in 5 minutes!

## Prerequisites

- Dart SDK 3.7.2+ ([Install Dart](https://dart.dev/get-dart))
- OR Docker ([Install Docker](https://docs.docker.com/get-docker/))

## Option 1: Run with Dart (Development)

### 1. Install Dependencies

```bash
cd face_recognition_api
dart pub get
```

### 2. Generate API Key

```bash
dart run bin/generate_api_key.dart --name "My System" --permissions verify,register
```

Save the generated API key - you'll need it for all requests!

### 3. Start the Server

```bash
dart run bin/server.dart
```

You should see:
```
✅ Loaded 1 active API key(s)
✅ Initialized with 3 test students
🚀 Face Recognition API Server running on http://0.0.0.0:8080
```

### 4. Test It

```bash
# Health check
curl http://localhost:8080/health

# Should return:
# {"status":"ok","version":"1.0.0","timestamp":"..."}
```

## Option 2: Run with Docker (Production)

### 1. Build and Run

```bash
cd face_recognition_api
docker-compose up -d
```

### 2. Check Status

```bash
docker-compose logs -f
```

### 3. Generate API Key

```bash
docker-compose exec face-recognition-api dart run bin/generate_api_key.dart --name "Production"
```

## Your First API Call

### Using cURL

```bash
# Replace YOUR_API_KEY with your generated key
export API_KEY="frapi_demo_key_12345678901234567890123456789012"

# Verify a student (you'll need actual image files)
curl -X POST http://localhost:8080/api/v1/verify \
  -H "X-API-Key: $API_KEY" \
  -F "id_image=@path/to/id_card.jpg" \
  -F "face_image=@path/to/face_photo.jpg"
```

### Using Python

```python
import requests

API_KEY = "frapi_demo_key_12345678901234567890123456789012"

# Verify student
with open("id_card.jpg", "rb") as id_img, \
     open("face.jpg", "rb") as face_img:
    
    response = requests.post(
        "http://localhost:8080/api/v1/verify",
        headers={"X-API-Key": API_KEY},
        files={
            "id_image": id_img,
            "face_image": face_img
        }
    )
    
    print(response.json())
```

### Using Node.js

```javascript
const FormData = require('form-data');
const fs = require('fs');
const axios = require('axios');

const API_KEY = "frapi_demo_key_12345678901234567890123456789012";

const form = new FormData();
form.append('id_image', fs.createReadStream('id_card.jpg'));
form.append('face_image', fs.createReadStream('face.jpg'));

axios.post('http://localhost:8080/api/v1/verify', form, {
  headers: {
    ...form.getHeaders(),
    'X-API-Key': API_KEY
  }
}).then(response => {
  console.log(response.data);
});
```

## Test Students

The API comes with 3 test students:

| Student ID | Display ID | Name | Department |
|------------|------------|------|------------|
| 2643552 | 26-4-3552 | Test | AI |
| 2648510 | 26-4-8510 | Dwight | AI |
| 2649357 | 26-4-9357 | Victor | AI |

## API Endpoints

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/health` | GET | Health check |
| `/api/v1/verify` | POST | Complete verification (ID + Face) |
| `/api/v1/scan-id` | POST | Extract student ID from card |
| `/api/v1/verify-face` | POST | Verify face against student |
| `/api/v1/register` | POST | Register new student |
| `/api/v1/student/{id}` | GET | Get student info |

## Common Issues

### "No cameras available"

This is normal for a backend API. The camera functionality is only used when processing uploaded images.

### "API key is required"

Make sure you're including the `X-API-Key` header in your requests:
```bash
-H "X-API-Key: your-api-key-here"
```

### "Student not found"

The test students have specific IDs. Make sure your ID card image contains one of:
- 2643552
- 2648510
- 2649357

Or register a new student first.

### Port already in use

Change the port:
```bash
PORT=8081 dart run bin/server.dart
```

## Next Steps

1. **Read the full documentation**: See [README.md](README.md)
2. **Integration guide**: See [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md)
3. **Deployment guide**: See [DEPLOYMENT.md](DEPLOYMENT.md)
4. **Example clients**: Check the `examples/` directory

## Getting Help

- Check the logs for error messages
- Review the API documentation in README.md
- Test with the example clients in `examples/`
- Verify your API key is active in `config/api_keys.json`

## Security Reminder

⚠️ **Important**: 
- Never commit `config/api_keys.json` to version control
- Use HTTPS in production
- Rotate API keys regularly
- Implement rate limiting
- Monitor API usage

## What's Next?

Now that your API is running, you can:

1. **Register your own students**:
```bash
curl -X POST http://localhost:8080/api/v1/register \
  -H "X-API-Key: $API_KEY" \
  -F "student_id=2650001" \
  -F "name=John Doe" \
  -F "department=CS" \
  -F "year=2026" \
  -F "email=john@example.com" \
  -F "face_images=@face1.jpg" \
  -F "face_images=@face2.jpg"
```

2. **Integrate with your system**: See INTEGRATION_GUIDE.md

3. **Deploy to production**: See DEPLOYMENT.md

4. **Monitor and scale**: Set up logging and monitoring

Happy coding! 🚀
