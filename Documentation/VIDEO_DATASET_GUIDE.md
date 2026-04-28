# Video & Dataset Storage Guide

Complete guide for recording facial recognition videos and storing them in a dataset for training and analysis.

## Overview

The API now supports:

1. **Single Image Storage** - Store individual face photos
2. **Video Frame Storage** - Store multiple frames from video recordings
3. **Dataset Management** - Organize, retrieve, and delete stored data
4. **Statistics** - Track dataset size and contents

## Important: Privacy & Storage

⚠️ **By default, the API does NOT store images or videos**

The standard verification flow:
```
Upload Image → Process → Extract Embedding → Delete Image
```

**Dataset storage is OPTIONAL** and must be explicitly enabled for:
- Building training datasets
- Improving face recognition models
- Audit trails and compliance
- Research and analysis

## Configuration

### Enable Dataset Storage

Set environment variable:
```bash
export DATASET_PATH=/path/to/dataset
# Default: data/face_dataset
```

### Directory Structure

```
data/face_dataset/
├── 2643552/                    # Student ID
│   ├── 2643552_1234567890.jpg  # Single images
│   ├── 2643552_1234567891_frontal.jpg
│   ├── video_session123/       # Video session
│   │   ├── frame_0000.jpg
│   │   ├── frame_0001.jpg
│   │   ├── frame_0002.jpg
│   │   └── session_metadata.json
│   └── video_session124/
│       ├── frame_0000.jpg
│       └── session_metadata.json
├── 2648510/
│   └── ...
└── stats.json
```

## API Endpoints

### 1. Store Single Image

```http
POST /api/v1/dataset/store
Content-Type: multipart/form-data
X-API-Key: your-api-key-here

Form Data:
- student_id: String (required)
- images: File (required)
- label: String (optional, e.g., "frontal", "left_profile")
- metadata: JSON string (optional)
```

**Response:**
```json
{
  "success": true,
  "type": "single_image",
  "studentId": "2643552",
  "filename": "2643552_1234567890_frontal.jpg",
  "path": "/data/face_dataset/2643552/2643552_1234567890_frontal.jpg",
  "message": "Image stored successfully"
}
```

### 2. Store Video Frames

```http
POST /api/v1/dataset/store
Content-Type: multipart/form-data
X-API-Key: your-api-key-here

Form Data:
- student_id: String (required)
- frames: File[] (multiple files, required)
- session_id: String (optional, auto-generated if not provided)
- metadata: JSON string (optional)
```

**Response:**
```json
{
  "success": true,
  "type": "video_frames",
  "studentId": "2643552",
  "sessionId": "1234567890",
  "frameCount": 30,
  "message": "Video frames stored successfully"
}
```

### 3. Get Dataset Statistics

```http
GET /api/v1/dataset/stats
X-API-Key: your-api-key-here
```

**Response:**
```json
{
  "success": true,
  "stats": {
    "totalStudents": 150,
    "totalImages": 4500,
    "totalSize": 524288000,
    "totalSizeMB": "500.00"
  }
}
```

### 4. Get Student Images

```http
GET /api/v1/dataset/student/{student_id}
X-API-Key: your-api-key-here
```

**Response:**
```json
{
  "success": true,
  "studentId": "2643552",
  "imageCount": 35,
  "images": [
    "/data/face_dataset/2643552/2643552_1234567890.jpg",
    "/data/face_dataset/2643552/video_session123/frame_0000.jpg",
    "/data/face_dataset/2643552/video_session123/frame_0001.jpg"
  ]
}
```

### 5. Delete Student Dataset

```http
DELETE /api/v1/dataset/student/{student_id}
X-API-Key: your-api-key-here
```

**Response:**
```json
{
  "success": true,
  "message": "Dataset deleted successfully"
}
```

## Use Cases

### Use Case 1: Record Verification Video

Capture video during verification and store frames for audit trail.

```python
import requests
import cv2

def record_verification_video(student_id, duration_seconds=3):
    """Record video during verification"""
    
    # Capture video
    cap = cv2.VideoCapture(0)
    frames = []
    fps = 10  # Capture 10 frames per second
    
    for i in range(duration_seconds * fps):
        ret, frame = cap.read()
        if ret:
            # Save frame temporarily
            frame_path = f'temp_frame_{i}.jpg'
            cv2.imwrite(frame_path, frame)
            frames.append(frame_path)
    
    cap.release()
    
    # Upload frames to dataset
    files = {
        f'frames': [
            open(frame, 'rb') for frame in frames
        ]
    }
    
    data = {
        'student_id': student_id,
        'session_id': f'verification_{int(time.time())}',
        'metadata': json.dumps({
            'type': 'verification',
            'duration': duration_seconds,
            'fps': fps
        })
    }
    
    response = requests.post(
        'http://localhost:8080/api/v1/dataset/store',
        headers={'X-API-Key': 'your-api-key'},
        files=files,
        data=data
    )
    
    # Cleanup temp files
    for frame in frames:
        os.remove(frame)
    
    # Close file handles
    for f in files['frames']:
        f.close()
    
    return response.json()

# Usage
result = record_verification_video('2643552', duration_seconds=3)
print(f"Stored {result['frameCount']} frames")
```

### Use Case 2: Build Training Dataset

Collect multiple face angles for better recognition.

```python
def collect_training_data(student_id, name):
    """Collect face images from different angles"""
    
    angles = ['frontal', 'left_profile', 'right_profile', 'slight_left', 'slight_right']
    
    print(f"Collecting training data for {name}")
    
    for angle in angles:
        input(f"Press Enter when ready for {angle} photo...")
        
        # Capture image
        cap = cv2.VideoCapture(0)
        ret, frame = cap.read()
        cap.release()
        
        if ret:
            # Save temporarily
            temp_path = f'temp_{angle}.jpg'
            cv2.imwrite(temp_path, frame)
            
            # Upload to dataset
            with open(temp_path, 'rb') as img:
                response = requests.post(
                    'http://localhost:8080/api/v1/dataset/store',
                    headers={'X-API-Key': 'your-api-key'},
                    files={'images': img},
                    data={
                        'student_id': student_id,
                        'label': angle,
                        'metadata': json.dumps({
                            'name': name,
                            'angle': angle,
                            'timestamp': datetime.now().isoformat()
                        })
                    }
                )
            
            os.remove(temp_path)
            
            if response.json()['success']:
                print(f"✅ {angle} stored")
            else:
                print(f"❌ {angle} failed")

# Usage
collect_training_data('2643552', 'John Doe')
```

### Use Case 3: Continuous Video Recording

Record continuous video stream and store periodically.

```python
import threading
import queue

class VideoRecorder:
    def __init__(self, student_id, api_key):
        self.student_id = student_id
        self.api_key = api_key
        self.frame_queue = queue.Queue()
        self.recording = False
    
    def start_recording(self):
        """Start recording video"""
        self.recording = True
        
        # Start capture thread
        capture_thread = threading.Thread(target=self._capture_frames)
        capture_thread.start()
        
        # Start upload thread
        upload_thread = threading.Thread(target=self._upload_frames)
        upload_thread.start()
    
    def stop_recording(self):
        """Stop recording"""
        self.recording = False
    
    def _capture_frames(self):
        """Capture frames from camera"""
        cap = cv2.VideoCapture(0)
        
        while self.recording:
            ret, frame = cap.read()
            if ret:
                self.frame_queue.put(frame)
            time.sleep(0.1)  # 10 FPS
        
        cap.release()
    
    def _upload_frames(self):
        """Upload frames in batches"""
        batch_size = 30  # Upload every 30 frames (3 seconds at 10 FPS)
        batch = []
        
        while self.recording or not self.frame_queue.empty():
            try:
                frame = self.frame_queue.get(timeout=1)
                batch.append(frame)
                
                if len(batch) >= batch_size:
                    self._upload_batch(batch)
                    batch = []
            except queue.Empty:
                continue
        
        # Upload remaining frames
        if batch:
            self._upload_batch(batch)
    
    def _upload_batch(self, frames):
        """Upload a batch of frames"""
        temp_files = []
        
        # Save frames temporarily
        for i, frame in enumerate(frames):
            temp_path = f'temp_batch_{i}.jpg'
            cv2.imwrite(temp_path, frame)
            temp_files.append(temp_path)
        
        # Upload
        files = {
            'frames': [open(f, 'rb') for f in temp_files]
        }
        
        try:
            response = requests.post(
                'http://localhost:8080/api/v1/dataset/store',
                headers={'X-API-Key': self.api_key},
                files=files,
                data={'student_id': self.student_id}
            )
            
            if response.json()['success']:
                print(f"✅ Uploaded {len(frames)} frames")
        finally:
            # Cleanup
            for f in files['frames']:
                f.close()
            for temp_file in temp_files:
                os.remove(temp_file)

# Usage
recorder = VideoRecorder('2643552', 'your-api-key')
recorder.start_recording()

# Record for 10 seconds
time.sleep(10)

recorder.stop_recording()
```

### Use Case 4: Export Dataset for Training

Export dataset in format suitable for ML training.

```python
def export_dataset_for_training(output_dir='training_dataset'):
    """Export dataset in training format"""
    
    # Get all students
    response = requests.get(
        'http://localhost:8080/api/v1/dataset/stats',
        headers={'X-API-Key': 'your-api-key'}
    )
    
    stats = response.json()['stats']
    print(f"Exporting dataset: {stats['totalStudents']} students, {stats['totalImages']} images")
    
    # Create output directory
    os.makedirs(output_dir, exist_ok=True)
    
    # Get list of students (you'd need to implement this endpoint or query your DB)
    students = get_all_student_ids()  # Your implementation
    
    for student_id in students:
        # Get student images
        response = requests.get(
            f'http://localhost:8080/api/v1/dataset/student/{student_id}',
            headers={'X-API-Key': 'your-api-key'}
        )
        
        if response.json()['success']:
            images = response.json()['images']
            
            # Create student directory
            student_dir = os.path.join(output_dir, student_id)
            os.makedirs(student_dir, exist_ok=True)
            
            # Copy images
            for img_path in images:
                if os.path.exists(img_path):
                    filename = os.path.basename(img_path)
                    dest_path = os.path.join(student_dir, filename)
                    shutil.copy(img_path, dest_path)
            
            print(f"✅ Exported {len(images)} images for student {student_id}")
    
    print(f"\n✅ Dataset exported to {output_dir}")

# Usage
export_dataset_for_training()
```

## Best Practices

### Storage Management

1. **Regular Cleanup**: Delete old sessions periodically
2. **Compression**: Compress images to save space
3. **Backup**: Regular backups of dataset
4. **Privacy**: Implement data retention policies
5. **Access Control**: Restrict dataset access

### Video Recording

1. **Frame Rate**: 10-15 FPS is sufficient
2. **Duration**: 2-5 seconds per session
3. **Quality**: Balance quality vs storage
4. **Lighting**: Ensure good lighting
5. **Angles**: Capture multiple angles

### Dataset Organization

1. **Labeling**: Use descriptive labels
2. **Metadata**: Store context information
3. **Versioning**: Track dataset versions
4. **Documentation**: Document collection process

## Privacy & Compliance

### GDPR Compliance

```python
def handle_data_deletion_request(student_id):
    """Handle GDPR data deletion request"""
    
    # Delete from dataset
    response = requests.delete(
        f'http://localhost:8080/api/v1/dataset/student/{student_id}',
        headers={'X-API-Key': 'your-api-key'}
    )
    
    if response.json()['success']:
        print(f"✅ Dataset deleted for student {student_id}")
        
        # Also delete from database
        # delete_student_from_database(student_id)
        
        # Log deletion
        log_data_deletion(student_id, datetime.now())
```

### Data Retention Policy

```python
def cleanup_old_data(days=90):
    """Delete data older than specified days"""
    
    cutoff_date = datetime.now() - timedelta(days=days)
    
    # Get all students
    students = get_all_student_ids()
    
    for student_id in students:
        # Get student images
        response = requests.get(
            f'http://localhost:8080/api/v1/dataset/student/{student_id}',
            headers={'X-API-Key': 'your-api-key'}
        )
        
        if response.json()['success']:
            images = response.json()['images']
            
            for img_path in images:
                # Check file age
                if os.path.exists(img_path):
                    file_time = datetime.fromtimestamp(os.path.getmtime(img_path))
                    
                    if file_time < cutoff_date:
                        os.remove(img_path)
                        print(f"Deleted old image: {img_path}")
```

## Security

1. **API Key Required**: All dataset operations require authentication
2. **Permission Check**: Only keys with 'register' permission can store/delete
3. **Path Validation**: Prevent directory traversal attacks
4. **File Type Validation**: Only allow image files
5. **Size Limits**: Enforce maximum file sizes

## Troubleshooting

### "Permission Denied"
- Ensure API key has 'register' permission
- Check file system permissions

### "Storage Failed"
- Check disk space
- Verify DATASET_PATH is writable
- Check file permissions

### "Too Many Files"
- Implement cleanup policy
- Use compression
- Archive old data

## Summary

**Default Behavior**: Images are NOT stored
**Optional Storage**: Enable for training/audit purposes
**Privacy First**: Implement retention policies
**Compliance**: Support data deletion requests

For most use cases, you DON'T need to store images. Only enable dataset storage when you specifically need it for training or compliance.
