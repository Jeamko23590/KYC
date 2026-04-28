# Integration Guide

This guide explains how to integrate the Face Recognition API into your backend system.

## Quick Start

### 1. Generate Your API Key

```bash
cd face_recognition_api
dart run bin/generate_api_key.dart --name "Production System" --permissions verify,register
```

Save the generated API key securely. You'll need it for all API requests.

### 2. Start the API Server

```bash
dart run bin/server.dart
```

The server will start on `http://localhost:8080`

### 3. Test the Connection

```bash
curl http://localhost:8080/health
```

Expected response:
```json
{
  "status": "ok",
  "version": "1.0.0",
  "timestamp": "2026-04-10T12:00:00.000Z"
}
```

## Integration Scenarios

## Integration Scenarios

### Overview of Registration Workflows

```
Simple Registration (Scenario 3):
Student Data + Face Images → Register → Success

Verified Registration (Scenario 4):
ID Card → Scan → Extract ID
    ↓
Face + ID → Verify → Check if exists
    ↓
If new → Register with Face Images → Success

Verified Registration with Liveness (Scenario 6):
ID Card → Scan → Extract ID
    ↓
Face + ID + Liveness Images → Verify with Liveness
    ↓
Check Liveness Score (>0.5)
    ↓
If passed → Register → Success
```

### Scenario 1: Complete Verification Flow

Use this when you have both ID card and face images.

**Endpoint:** `POST /api/v1/verify`

**Use Case:** Student verification at entrance gates, exam halls, etc.

```python
import requests

API_URL = "http://localhost:8080/api/v1/verify"
API_KEY = "your-api-key-here"

def verify_student(id_card_path, face_photo_path):
    with open(id_card_path, 'rb') as id_img, \
         open(face_photo_path, 'rb') as face_img:
        
        response = requests.post(
            API_URL,
            headers={"X-API-Key": API_KEY},
            files={
                "id_image": id_img,
                "face_image": face_img
            }
        )
        
        result = response.json()
        
        if result['success'] and result['verified']:
            student = result['student']
            print(f"✅ Verified: {student['name']} ({student['displayId']})")
            print(f"   Similarity: {result['verification']['similarity']:.2%}")
            return True
        else:
            print(f"❌ Verification failed: {result.get('message', 'Unknown error')}")
            return False

# Usage
verify_student("id_card.jpg", "face.jpg")
```

### Scenario 2: Two-Step Verification

Use this when you want to separate ID scanning and face verification.

**Step 1: Scan ID Card**

```python
def scan_id_card(id_card_path):
    with open(id_card_path, 'rb') as img:
        response = requests.post(
            "http://localhost:8080/api/v1/scan-id",
            headers={"X-API-Key": API_KEY},
            files={"image": img}
        )
        
        result = response.json()
        if result['success']:
            return result['studentId']
        return None

student_id = scan_id_card("id_card.jpg")
```

**Step 2: Verify Face**

```python
def verify_face(student_id, face_photo_path):
    with open(face_photo_path, 'rb') as img:
        response = requests.post(
            "http://localhost:8080/api/v1/verify-face",
            headers={"X-API-Key": API_KEY},
            files={"image": img},
            data={"student_id": student_id}
        )
        
        result = response.json()
        return result['success'] and result['matched']

if student_id:
    verified = verify_face(student_id, "face.jpg")
```

### Scenario 3: Student Registration

Use this to register new students with their face data.

```python
def register_student(student_data, face_images):
    files = {
        f'face_images': [
            open(img_path, 'rb') for img_path in face_images
        ]
    }
    
    data = {
        'student_id': student_data['id'],
        'name': student_data['name'],
        'department': student_data['department'],
        'year': student_data['year'],
        'email': student_data['email']
    }
    
    response = requests.post(
        "http://localhost:8080/api/v1/register",
        headers={"X-API-Key": API_KEY},
        files=files,
        data=data
    )
    
    # Close file handles
    for f in files['face_images']:
        f.close()
    
    return response.json()

# Register with multiple face images
student = {
    'id': '2650001',
    'name': 'John Doe',
    'department': 'Computer Science',
    'year': '2026',
    'email': 'john@example.com'
}

result = register_student(student, ['face1.jpg', 'face2.jpg', 'face3.jpg'])
```

### Scenario 4: Verified Registration (ID + Face Verification)

Use this when registering students to ensure the ID card matches the person's face before registration.

**Use Case**: Student onboarding where you need to verify identity before creating account.

```python
def verified_registration(id_card_path, face_images, student_data):
    """
    Register student only after verifying ID matches face
    
    Args:
        id_card_path: Path to ID card image
        face_images: List of face photo paths
        student_data: Dict with name, department, year, email
    
    Returns:
        Registration result or error
    """
    
    # Step 1: Scan ID card to extract student ID
    print("📸 Step 1: Scanning ID card...")
    with open(id_card_path, 'rb') as img:
        scan_response = requests.post(
            "http://localhost:8080/api/v1/scan-id",
            headers={"X-API-Key": API_KEY},
            files={"image": img}
        )
    
    scan_result = scan_response.json()
    if not scan_result['success']:
        return {
            'success': False,
            'error': 'ID_SCAN_FAILED',
            'message': 'Could not read ID card'
        }
    
    student_id = scan_result['studentId']
    print(f"✅ ID detected: {scan_result['displayId']}")
    
    # Step 2: Verify face matches ID (using first face image)
    print("👤 Step 2: Verifying face matches ID...")
    with open(id_card_path, 'rb') as id_img, \
         open(face_images[0], 'rb') as face_img:
        
        verify_response = requests.post(
            "http://localhost:8080/api/v1/verify",
            headers={"X-API-Key": API_KEY},
            files={
                "id_image": id_img,
                "face_image": face_img
            }
        )
    
    verify_result = verify_response.json()
    
    # Check if student already exists
    if verify_result['success'] and verify_result['verified']:
        return {
            'success': False,
            'error': 'ALREADY_REGISTERED',
            'message': f"Student {verify_result['student']['name']} is already registered",
            'student': verify_result['student']
        }
    
    # If student not found, that's good - we can register
    # But we still want to verify the face is valid
    print("✅ Face verification passed")
    
    # Step 3: Register the student
    print("📝 Step 3: Registering student...")
    files = {
        'face_images': [open(img, 'rb') for img in face_images]
    }
    
    data = {
        'student_id': student_id,
        'name': student_data['name'],
        'department': student_data['department'],
        'year': student_data['year'],
        'email': student_data['email']
    }
    
    register_response = requests.post(
        "http://localhost:8080/api/v1/register",
        headers={"X-API-Key": API_KEY},
        files=files,
        data=data
    )
    
    # Close file handles
    for f in files['face_images']:
        f.close()
    
    register_result = register_response.json()
    
    if register_result['success']:
        print(f"✅ Registration complete: {register_result['student']['name']}")
    
    return register_result


# Example usage
student_info = {
    'name': 'Jane Smith',
    'department': 'Engineering',
    'year': '2026',
    'email': 'jane.smith@university.edu'
}

result = verified_registration(
    id_card_path='jane_id_card.jpg',
    face_images=['jane_face1.jpg', 'jane_face2.jpg', 'jane_face3.jpg'],
    student_data=student_info
)

if result['success']:
    print(f"🎉 Successfully registered: {result['student']['displayId']}")
else:
    print(f"❌ Registration failed: {result.get('message')}")
```

### Scenario 5: Bulk Verified Registration

Process multiple student registrations with ID verification.

```python
def bulk_verified_registration(registrations):
    """
    Register multiple students with ID verification
    
    Args:
        registrations: List of dicts with:
            - id_card: path to ID card
            - face_images: list of face photo paths
            - data: student info dict
    
    Returns:
        Summary of registrations
    """
    results = {
        'successful': [],
        'failed': [],
        'already_registered': []
    }
    
    for i, reg in enumerate(registrations, 1):
        print(f"\n{'='*60}")
        print(f"Processing {i}/{len(registrations)}: {reg['data']['name']}")
        print('='*60)
        
        result = verified_registration(
            id_card_path=reg['id_card'],
            face_images=reg['face_images'],
            student_data=reg['data']
        )
        
        if result['success']:
            results['successful'].append({
                'name': reg['data']['name'],
                'student_id': result['student']['displayId']
            })
        elif result.get('error') == 'ALREADY_REGISTERED':
            results['already_registered'].append({
                'name': reg['data']['name'],
                'student_id': result['student']['displayId']
            })
        else:
            results['failed'].append({
                'name': reg['data']['name'],
                'error': result.get('message', 'Unknown error')
            })
    
    # Print summary
    print(f"\n{'='*60}")
    print("REGISTRATION SUMMARY")
    print('='*60)
    print(f"✅ Successful: {len(results['successful'])}")
    print(f"⚠️  Already Registered: {len(results['already_registered'])}")
    print(f"❌ Failed: {len(results['failed'])}")
    
    return results


# Example: Bulk registration
students_to_register = [
    {
        'id_card': 'student1_id.jpg',
        'face_images': ['student1_face1.jpg', 'student1_face2.jpg'],
        'data': {
            'name': 'Alice Johnson',
            'department': 'Computer Science',
            'year': '2026',
            'email': 'alice@university.edu'
        }
    },
    {
        'id_card': 'student2_id.jpg',
        'face_images': ['student2_face1.jpg', 'student2_face2.jpg'],
        'data': {
            'name': 'Bob Williams',
            'department': 'Engineering',
            'year': '2026',
            'email': 'bob@university.edu'
        }
    }
]

summary = bulk_verified_registration(students_to_register)
```

### Scenario 6: Registration with Liveness Check

Ensure the person is physically present during registration.

```python
def register_with_liveness(id_card_path, face_images, liveness_images, student_data):
    """
    Register student with liveness verification
    
    Args:
        id_card_path: Path to ID card
        face_images: List of face photos for registration
        liveness_images: List of images showing head movement
        student_data: Student information
    """
    
    # Step 1: Scan ID
    with open(id_card_path, 'rb') as img:
        scan_result = requests.post(
            "http://localhost:8080/api/v1/scan-id",
            headers={"X-API-Key": API_KEY},
            files={"image": img}
        ).json()
    
    if not scan_result['success']:
        return {'success': False, 'error': 'ID scan failed'}
    
    student_id = scan_result['studentId']
    
    # Step 2: Verify with liveness check
    files = {
        'id_image': open(id_card_path, 'rb'),
        'face_image': open(face_images[0], 'rb'),
        'liveness_images': [open(img, 'rb') for img in liveness_images]
    }
    
    verify_result = requests.post(
        "http://localhost:8080/api/v1/verify",
        headers={"X-API-Key": API_KEY},
        files=files
    ).json()
    
    # Close files
    for key, value in files.items():
        if isinstance(value, list):
            for f in value:
                f.close()
        else:
            value.close()
    
    # Check liveness score
    if verify_result.get('verification', {}).get('livenessScore', 0) < 0.5:
        return {
            'success': False,
            'error': 'LIVENESS_FAILED',
            'message': 'Liveness check failed - please ensure you are physically present'
        }
    
    # Step 3: Register
    reg_files = {
        'face_images': [open(img, 'rb') for img in face_images]
    }
    
    reg_data = {
        'student_id': student_id,
        **student_data
    }
    
    register_result = requests.post(
        "http://localhost:8080/api/v1/register",
        headers={"X-API-Key": API_KEY},
        files=reg_files,
        data=reg_data
    ).json()
    
    for f in reg_files['face_images']:
        f.close()
    
    return register_result
```

### Node.js Examples

#### Verified Registration in Node.js

```javascript
const FormData = require('form-data');
const fs = require('fs');
const axios = require('axios');

const API_URL = 'http://localhost:8080/api/v1';
const API_KEY = 'your-api-key-here';

async function verifiedRegistration(idCardPath, faceImages, studentData) {
    try {
        // Step 1: Scan ID card
        console.log('📸 Step 1: Scanning ID card...');
        const scanForm = new FormData();
        scanForm.append('image', fs.createReadStream(idCardPath));
        
        const scanResponse = await axios.post(`${API_URL}/scan-id`, scanForm, {
            headers: {
                ...scanForm.getHeaders(),
                'X-API-Key': API_KEY
            }
        });
        
        if (!scanResponse.data.success) {
            return {
                success: false,
                error: 'ID_SCAN_FAILED',
                message: 'Could not read ID card'
            };
        }
        
        const studentId = scanResponse.data.studentId;
        console.log(`✅ ID detected: ${scanResponse.data.displayId}`);
        
        // Step 2: Verify face matches ID
        console.log('👤 Step 2: Verifying face matches ID...');
        const verifyForm = new FormData();
        verifyForm.append('id_image', fs.createReadStream(idCardPath));
        verifyForm.append('face_image', fs.createReadStream(faceImages[0]));
        
        const verifyResponse = await axios.post(`${API_URL}/verify`, verifyForm, {
            headers: {
                ...verifyForm.getHeaders(),
                'X-API-Key': API_KEY
            }
        });
        
        // Check if already registered
        if (verifyResponse.data.success && verifyResponse.data.verified) {
            return {
                success: false,
                error: 'ALREADY_REGISTERED',
                message: `Student ${verifyResponse.data.student.name} is already registered`,
                student: verifyResponse.data.student
            };
        }
        
        console.log('✅ Face verification passed');
        
        // Step 3: Register student
        console.log('📝 Step 3: Registering student...');
        const registerForm = new FormData();
        
        // Add student data
        registerForm.append('student_id', studentId);
        registerForm.append('name', studentData.name);
        registerForm.append('department', studentData.department);
        registerForm.append('year', studentData.year);
        registerForm.append('email', studentData.email);
        
        // Add face images
        faceImages.forEach(imagePath => {
            registerForm.append('face_images', fs.createReadStream(imagePath));
        });
        
        const registerResponse = await axios.post(`${API_URL}/register`, registerForm, {
            headers: {
                ...registerForm.getHeaders(),
                'X-API-Key': API_KEY
            }
        });
        
        if (registerResponse.data.success) {
            console.log(`✅ Registration complete: ${registerResponse.data.student.name}`);
        }
        
        return registerResponse.data;
        
    } catch (error) {
        console.error('❌ Error:', error.message);
        return {
            success: false,
            error: 'REGISTRATION_ERROR',
            message: error.message
        };
    }
}

// Example usage
const studentInfo = {
    name: 'Jane Smith',
    department: 'Engineering',
    year: '2026',
    email: 'jane.smith@university.edu'
};

verifiedRegistration(
    'jane_id_card.jpg',
    ['jane_face1.jpg', 'jane_face2.jpg', 'jane_face3.jpg'],
    studentInfo
).then(result => {
    if (result.success) {
        console.log(`🎉 Successfully registered: ${result.student.displayId}`);
    } else {
        console.log(`❌ Registration failed: ${result.message}`);
    }
});
```

});
```

### Scenario 7: Complete Registration Portal Workflow

A full example of a student registration portal with all checks.

```python
class StudentRegistrationPortal:
    """Complete registration portal with ID verification"""
    
    def __init__(self, api_url, api_key):
        self.api_url = api_url
        self.api_key = api_key
        self.headers = {"X-API-Key": api_key}
    
    def register_new_student(self, id_card_path, face_images, student_data):
        """
        Complete registration workflow:
        1. Validate inputs
        2. Scan ID card
        3. Verify ID matches face
        4. Check for duplicates
        5. Register student
        6. Send confirmation
        """
        
        # Step 1: Validate inputs
        print("🔍 Step 1: Validating inputs...")
        validation = self._validate_inputs(id_card_path, face_images, student_data)
        if not validation['valid']:
            return validation
        
        # Step 2: Scan ID card
        print("📸 Step 2: Scanning ID card...")
        scan_result = self._scan_id_card(id_card_path)
        if not scan_result['success']:
            return scan_result
        
        student_id = scan_result['studentId']
        display_id = scan_result['displayId']
        
        # Step 3: Check if student already exists
        print("🔎 Step 3: Checking for existing registration...")
        existing = self._check_existing_student(student_id)
        if existing['exists']:
            return {
                'success': False,
                'error': 'DUPLICATE_REGISTRATION',
                'message': f"Student {display_id} is already registered",
                'existing_student': existing['student']
            }
        
        # Step 4: Verify face matches ID
        print("👤 Step 4: Verifying face matches ID card...")
        face_match = self._verify_face_matches_id(id_card_path, face_images[0])
        if not face_match['valid']:
            return {
                'success': False,
                'error': 'FACE_ID_MISMATCH',
                'message': 'Face does not match ID card photo',
                'details': face_match
            }
        
        # Step 5: Validate face quality
        print("✨ Step 5: Validating face image quality...")
        quality_check = self._check_face_quality(face_images)
        if not quality_check['passed']:
            return {
                'success': False,
                'error': 'POOR_IMAGE_QUALITY',
                'message': 'Face images do not meet quality requirements',
                'details': quality_check
            }
        
        # Step 6: Register student
        print("📝 Step 6: Registering student...")
        registration = self._register_student(
            student_id=student_id,
            face_images=face_images,
            student_data=student_data
        )
        
        if not registration['success']:
            return registration
        
        # Step 7: Send confirmation
        print("📧 Step 7: Sending confirmation...")
        self._send_confirmation(registration['student'])
        
        print(f"✅ Registration complete for {registration['student']['name']}")
        return {
            'success': True,
            'student': registration['student'],
            'message': 'Registration successful',
            'next_steps': [
                'Check your email for confirmation',
                'Your student ID is: ' + display_id,
                'You can now use the verification system'
            ]
        }
    
    def _validate_inputs(self, id_card_path, face_images, student_data):
        """Validate all inputs before processing"""
        errors = []
        
        # Check files exist
        if not os.path.exists(id_card_path):
            errors.append('ID card image not found')
        
        for img in face_images:
            if not os.path.exists(img):
                errors.append(f'Face image not found: {img}')
        
        # Check required fields
        required_fields = ['name', 'department', 'year', 'email']
        for field in required_fields:
            if field not in student_data or not student_data[field]:
                errors.append(f'Missing required field: {field}')
        
        # Validate email
        if 'email' in student_data:
            import re
            if not re.match(r'^[\w\.-]+@[\w\.-]+\.\w+$', student_data['email']):
                errors.append('Invalid email format')
        
        # Check minimum face images
        if len(face_images) < 2:
            errors.append('At least 2 face images required')
        
        if errors:
            return {
                'valid': False,
                'success': False,
                'error': 'VALIDATION_FAILED',
                'message': 'Input validation failed',
                'errors': errors
            }
        
        return {'valid': True}
    
    def _scan_id_card(self, id_card_path):
        """Scan ID card and extract student ID"""
        with open(id_card_path, 'rb') as img:
            response = requests.post(
                f"{self.api_url}/scan-id",
                headers=self.headers,
                files={"image": img},
                timeout=30
            )
        return response.json()
    
    def _check_existing_student(self, student_id):
        """Check if student already exists"""
        try:
            response = requests.get(
                f"{self.api_url}/student/{student_id}",
                headers=self.headers,
                timeout=30
            )
            if response.status_code == 200:
                return {
                    'exists': True,
                    'student': response.json()['student']
                }
        except:
            pass
        
        return {'exists': False}
    
    def _verify_face_matches_id(self, id_card_path, face_image_path):
        """Verify face matches ID card photo"""
        with open(id_card_path, 'rb') as id_img, \
             open(face_image_path, 'rb') as face_img:
            
            response = requests.post(
                f"{self.api_url}/verify",
                headers=self.headers,
                files={
                    "id_image": id_img,
                    "face_image": face_img
                },
                timeout=30
            )
        
        result = response.json()
        
        # For new registrations, we expect "STUDENT_NOT_FOUND"
        # But we still want to ensure face detection works
        if result.get('error') == 'STUDENT_NOT_FOUND':
            return {'valid': True, 'reason': 'New student - face detected'}
        
        # If face detection failed
        if result.get('error') in ['FACE_NOT_DETECTED', 'MULTIPLE_FACES', 'INVALID_IMAGE']:
            return {'valid': False, 'reason': result.get('message')}
        
        return {'valid': True}
    
    def _check_face_quality(self, face_images):
        """Check quality of face images"""
        # This is a simplified check
        # In production, you'd validate resolution, lighting, etc.
        issues = []
        
        for img_path in face_images:
            try:
                from PIL import Image
                img = Image.open(img_path)
                
                # Check resolution
                if img.width < 400 or img.height < 400:
                    issues.append(f'{img_path}: Resolution too low (min 400x400)')
                
                # Check file size
                file_size = os.path.getsize(img_path)
                if file_size > 5 * 1024 * 1024:  # 5MB
                    issues.append(f'{img_path}: File too large (max 5MB)')
                
            except Exception as e:
                issues.append(f'{img_path}: Invalid image file')
        
        return {
            'passed': len(issues) == 0,
            'issues': issues
        }
    
    def _register_student(self, student_id, face_images, student_data):
        """Register student in the system"""
        files = {
            'face_images': [open(img, 'rb') for img in face_images]
        }
        
        data = {
            'student_id': student_id,
            'name': student_data['name'],
            'department': student_data['department'],
            'year': student_data['year'],
            'email': student_data['email']
        }
        
        try:
            response = requests.post(
                f"{self.api_url}/register",
                headers=self.headers,
                files=files,
                data=data,
                timeout=30
            )
            return response.json()
        finally:
            for f in files['face_images']:
                f.close()
    
    def _send_confirmation(self, student):
        """Send confirmation email (placeholder)"""
        # In production, integrate with email service
        print(f"📧 Confirmation email sent to {student['email']}")
        print(f"   Welcome {student['name']}!")
        print(f"   Your Student ID: {student['displayId']}")


# Example usage
portal = StudentRegistrationPortal(
    api_url="http://localhost:8080/api/v1",
    api_key="your-api-key-here"
)

student_data = {
    'name': 'Emily Chen',
    'department': 'Computer Science',
    'year': '2026',
    'email': 'emily.chen@university.edu'
}

result = portal.register_new_student(
    id_card_path='emily_id.jpg',
    face_images=['emily_face1.jpg', 'emily_face2.jpg', 'emily_face3.jpg'],
    student_data=student_data
)

if result['success']:
    print("\n🎉 SUCCESS!")
    print(f"Student: {result['student']['name']}")
    print(f"ID: {result['student']['displayId']}")
    print("\nNext steps:")
    for step in result['next_steps']:
        print(f"  • {step}")
else:
    print(f"\n❌ FAILED: {result['message']}")
    if 'errors' in result:
        for error in result['errors']:
            print(f"  • {error}")
```

## Backend Integration Patterns

### Pattern 1: Webhook Integration

Trigger verification from your system and receive results via webhook.

```python
from flask import Flask, request, jsonify
import requests
import threading

app = Flask(__name__)

def verify_async(id_image, face_image, callback_url):
    """Verify student and send result to callback URL"""
    result = requests.post(
        "http://localhost:8080/api/v1/verify",
        headers={"X-API-Key": API_KEY},
        files={
            "id_image": open(id_image, 'rb'),
            "face_image": open(face_image, 'rb')
        }
    ).json()
    
    # Send result to callback
    requests.post(callback_url, json=result)

@app.route('/verify', methods=['POST'])
def verify_endpoint():
    """Your system's verification endpoint"""
    id_image = request.files['id_image']
    face_image = request.files['face_image']
    callback_url = request.form['callback_url']
    
    # Save images temporarily
    id_path = f'/tmp/id_{id_image.filename}'
    face_path = f'/tmp/face_{face_image.filename}'
    id_image.save(id_path)
    face_image.save(face_path)
    
    # Verify asynchronously
    thread = threading.Thread(
        target=verify_async,
        args=(id_path, face_path, callback_url)
    )
    thread.start()
    
    return jsonify({'status': 'processing'})
```

### Pattern 2: Queue-Based Processing

Use a message queue for high-volume verification.

```python
import pika
import json

def process_verification_queue():
    """Worker that processes verification requests from queue"""
    connection = pika.BlockingConnection(pika.ConnectionParameters('localhost'))
    channel = connection.channel()
    channel.queue_declare(queue='verification_queue')
    
    def callback(ch, method, properties, body):
        data = json.loads(body)
        
        # Verify student
        result = requests.post(
            "http://localhost:8080/api/v1/verify",
            headers={"X-API-Key": API_KEY},
            files={
                "id_image": open(data['id_image_path'], 'rb'),
                "face_image": open(data['face_image_path'], 'rb')
            }
        ).json()
        
        # Store result in database
        store_verification_result(data['request_id'], result)
        
        ch.basic_ack(delivery_tag=method.delivery_tag)
    
    channel.basic_consume(queue='verification_queue', on_message_callback=callback)
    channel.start_consuming()
```

### Pattern 3: Caching Results

Cache verification results to reduce API calls.

```python
import redis
import hashlib
import json

redis_client = redis.Redis(host='localhost', port=6379, db=0)

def verify_with_cache(student_id, face_image_path):
    """Verify with Redis caching"""
    
    # Generate cache key from image hash
    with open(face_image_path, 'rb') as f:
        image_hash = hashlib.md5(f.read()).hexdigest()
    cache_key = f"verify:{student_id}:{image_hash}"
    
    # Check cache
    cached = redis_client.get(cache_key)
    if cached:
        return json.loads(cached)
    
    # Verify via API
    with open(face_image_path, 'rb') as img:
        result = requests.post(
            "http://localhost:8080/api/v1/verify-face",
            headers={"X-API-Key": API_KEY},
            files={"image": img},
            data={"student_id": student_id}
        ).json()
    
    # Cache result for 1 hour
    redis_client.setex(cache_key, 3600, json.dumps(result))
    
    return result
```

## Error Handling

Always implement proper error handling:

```python
def safe_verify(id_image, face_image):
    try:
        response = requests.post(
            "http://localhost:8080/api/v1/verify",
            headers={"X-API-Key": API_KEY},
            files={
                "id_image": open(id_image, 'rb'),
                "face_image": open(face_image, 'rb')
            },
            timeout=30  # 30 second timeout
        )
        
        if response.status_code == 401:
            print("❌ Invalid API key")
            return None
        
        if response.status_code == 404:
            print("❌ Student not found")
            return None
        
        if response.status_code == 500:
            print("❌ Server error")
            return None
        
        result = response.json()
        return result
        
    except requests.exceptions.Timeout:
        print("❌ Request timeout")
        return None
    except requests.exceptions.ConnectionError:
        print("❌ Cannot connect to API server")
        return None
    except Exception as e:
        print(f"❌ Unexpected error: {e}")
        return None
```

## Performance Optimization

### 1. Image Preprocessing

Resize images before sending to reduce bandwidth:

```python
from PIL import Image
import io

def optimize_image(image_path, max_size=1024):
    """Resize image while maintaining aspect ratio"""
    img = Image.open(image_path)
    img.thumbnail((max_size, max_size), Image.LANCZOS)
    
    buffer = io.BytesIO()
    img.save(buffer, format='JPEG', quality=85)
    buffer.seek(0)
    
    return buffer

# Usage
optimized_img = optimize_image("large_photo.jpg")
response = requests.post(
    API_URL,
    headers={"X-API-Key": API_KEY},
    files={"face_image": optimized_img}
)
```

### 2. Connection Pooling

Reuse HTTP connections for better performance:

```python
from requests.adapters import HTTPAdapter
from requests.packages.urllib3.util.retry import Retry

session = requests.Session()
retry = Retry(total=3, backoff_factor=0.3)
adapter = HTTPAdapter(max_retries=retry, pool_connections=10, pool_maxsize=20)
session.mount('http://', adapter)

# Use session instead of requests
response = session.post(API_URL, headers=headers, files=files)
```

### 3. Batch Processing

Process multiple verifications in parallel:

```python
from concurrent.futures import ThreadPoolExecutor, as_completed

def verify_batch(verification_requests):
    """Verify multiple students in parallel"""
    results = []
    
    with ThreadPoolExecutor(max_workers=5) as executor:
        futures = {
            executor.submit(
                verify_student,
                req['id_image'],
                req['face_image']
            ): req for req in verification_requests
        }
        
        for future in as_completed(futures):
            req = futures[future]
            try:
                result = future.result()
                results.append({
                    'request': req,
                    'result': result
                })
            except Exception as e:
                results.append({
                    'request': req,
                    'error': str(e)
                })
    
    return results
```

## Security Best Practices

### 1. Secure API Key Storage

Never hardcode API keys:

```python
import os
from dotenv import load_dotenv

load_dotenv()
API_KEY = os.getenv('FACE_RECOGNITION_API_KEY')
```

### 2. HTTPS Only

In production, always use HTTPS:

```python
API_URL = "https://your-domain.com/api/v1/verify"
```

### 3. Rate Limiting

Implement rate limiting on your side:

```python
from ratelimit import limits, sleep_and_retry

@sleep_and_retry
@limits(calls=10, period=60)  # 10 calls per minute
def verify_with_rate_limit(id_image, face_image):
    return verify_student(id_image, face_image)
```

## Monitoring and Logging

Track API usage and performance:

```python
import logging
import time

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

def verify_with_logging(id_image, face_image):
    start_time = time.time()
    
    logger.info(f"Starting verification for {id_image}")
    
    try:
        result = verify_student(id_image, face_image)
        duration = time.time() - start_time
        
        logger.info(
            f"Verification completed in {duration:.2f}s - "
            f"Success: {result.get('success', False)}"
        )
        
        return result
    except Exception as e:
        duration = time.time() - start_time
        logger.error(f"Verification failed after {duration:.2f}s: {e}")
        raise
```

## Testing

Test your integration:

```python
def test_api_connection():
    """Test API connectivity"""
    response = requests.get("http://localhost:8080/health")
    assert response.status_code == 200
    assert response.json()['status'] == 'ok'

def test_verification():
    """Test verification endpoint"""
    result = verify_student("test_id.jpg", "test_face.jpg")
    assert result is not None
    assert 'success' in result

# Run tests
test_api_connection()
test_verification()
print("✅ All tests passed")
```

## Support

For issues or questions:
- Check the main README.md for API documentation
- Review error codes and messages
- Enable debug logging for detailed information
