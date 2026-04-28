# ID Card Analysis Guide

Complete guide for extracting all text details from ID cards, extracting photos, and comparing faces.

## Overview

The `/api/v1/analyze-id` endpoint provides comprehensive ID card analysis:

1. **Full OCR** - Extract ALL text from the ID card
2. **Structured Parsing** - Parse common fields (name, DOB, address, etc.)
3. **Photo Extraction** - Extract the ID card photo
4. **Face Comparison** - Compare ID photo with live face (optional)

## What Gets Extracted

### Text Fields

The API automatically detects and extracts:

| Field | Pattern | Example |
|-------|---------|---------|
| Student ID | `XX-X-XXXX` or 7+ digits | `26-4-3552` |
| Name | After "Name:" label | `John Doe` |
| Date of Birth | `DD/MM/YYYY` or `MM-DD-YYYY` | `01/15/2004` |
| Department | After "Department:" label | `Computer Science` |
| Year/Level | After "Year:" label | `2026` |
| Address | After "Address:" label | `123 Main St, City` |
| Email | Email pattern | `john@university.edu` |
| Phone | 10+ digits | `+1-555-123-4567` |

### Photo Extraction

- Detects face in ID card image
- Crops and extracts the photo
- Returns photo bounds (position and size)
- Temporarily saves for comparison

### Face Comparison

When `live_face` is provided:
- Compares live face with ID card photo
- Returns similarity score (0.0 - 1.0)
- Threshold: 0.60 (configurable)
- Provides match/no-match result

## Use Cases

### Use Case 1: Extract All ID Card Information

**Scenario**: You need to digitize ID card data for database entry.

```python
import requests

def extract_id_data(id_card_path):
    """Extract all information from ID card"""
    
    with open(id_card_path, 'rb') as img:
        response = requests.post(
            "http://localhost:8080/api/v1/analyze-id",
            headers={"X-API-Key": "your-api-key"},
            files={"id_card": img}
        )
    
    result = response.json()
    
    if result['success']:
        data = result['idCard']['parsedData']
        
        # Store in database
        student_record = {
            'student_id': data.get('studentId'),
            'name': data.get('name'),
            'department': data.get('department'),
            'year': data.get('year'),
            'dob': data.get('dateOfBirth'),
            'email': data.get('email'),
            'phone': data.get('phone'),
            'address': data.get('address')
        }
        
        return student_record
    
    return None

# Usage
student = extract_id_data('id_card.jpg')
print(student)
```

### Use Case 2: Verify Person Matches ID Card

**Scenario**: Verify that the person presenting the ID is the same person in the photo.

```python
def verify_id_holder(id_card_path, live_face_path):
    """Verify person matches their ID card"""
    
    with open(id_card_path, 'rb') as id_img, \
         open(live_face_path, 'rb') as face_img:
        
        response = requests.post(
            "http://localhost:8080/api/v1/analyze-id",
            headers={"X-API-Key": "your-api-key"},
            files={
                "id_card": id_img,
                "live_face": face_img
            }
        )
    
    result = response.json()
    
    if result['success']:
        # Get ID data
        id_data = result['idCard']['parsedData']
        
        # Check face match
        if 'faceComparison' in result:
            comparison = result['faceComparison']
            
            if comparison['matched']:
                return {
                    'verified': True,
                    'name': id_data.get('name'),
                    'student_id': id_data.get('studentId'),
                    'similarity': comparison['similarity'],
                    'message': 'Identity verified'
                }
            else:
                return {
                    'verified': False,
                    'message': 'Face does not match ID card',
                    'similarity': comparison['similarity']
                }
    
    return {'verified': False, 'message': 'Verification failed'}

# Usage
result = verify_id_holder('id_card.jpg', 'selfie.jpg')
if result['verified']:
    print(f"✅ Verified: {result['name']} ({result['student_id']})")
else:
    print(f"❌ {result['message']}")
```

### Use Case 3: Automated Check-In System

**Scenario**: Students scan their ID and take a selfie for automated check-in.

```python
class AutomatedCheckIn:
    def __init__(self, api_url, api_key):
        self.api_url = api_url
        self.api_key = api_key
    
    def check_in_student(self, id_card_path, selfie_path):
        """Process student check-in with ID verification"""
        
        print("📸 Scanning ID card...")
        
        with open(id_card_path, 'rb') as id_img, \
             open(selfie_path, 'rb') as face_img:
            
            response = requests.post(
                f"{self.api_url}/analyze-id",
                headers={"X-API-Key": self.api_key},
                files={
                    "id_card": id_img,
                    "live_face": face_img
                }
            )
        
        result = response.json()
        
        if not result['success']:
            return {
                'success': False,
                'message': 'Failed to process ID card'
            }
        
        id_data = result['idCard']['parsedData']
        student_id = id_data.get('studentId')
        name = id_data.get('name')
        
        # Check face match
        if 'faceComparison' not in result:
            return {
                'success': False,
                'message': 'Could not extract photo from ID card'
            }
        
        comparison = result['faceComparison']
        
        if not comparison['matched']:
            return {
                'success': False,
                'message': f'Face mismatch for {name}',
                'similarity': comparison['similarity']
            }
        
        # Record check-in
        check_in_record = {
            'student_id': student_id,
            'name': name,
            'timestamp': datetime.now().isoformat(),
            'similarity': comparison['similarity'],
            'verified': True
        }
        
        # Save to database
        self._save_check_in(check_in_record)
        
        return {
            'success': True,
            'message': f'Welcome, {name}!',
            'student_id': student_id,
            'check_in_time': check_in_record['timestamp']
        }
    
    def _save_check_in(self, record):
        """Save check-in record to database"""
        # Implement your database logic here
        print(f"✅ Check-in recorded: {record['name']}")

# Usage
check_in_system = AutomatedCheckIn(
    api_url="http://localhost:8080/api/v1",
    api_key="your-api-key"
)

result = check_in_system.check_in_student('id_card.jpg', 'selfie.jpg')
print(result['message'])
```

### Use Case 4: Bulk ID Card Processing

**Scenario**: Process multiple ID cards for batch registration.

```python
import os
from concurrent.futures import ThreadPoolExecutor, as_completed

def process_id_cards_batch(id_card_folder):
    """Process multiple ID cards in parallel"""
    
    id_cards = [
        os.path.join(id_card_folder, f)
        for f in os.listdir(id_card_folder)
        if f.endswith(('.jpg', '.jpeg', '.png'))
    ]
    
    results = []
    
    with ThreadPoolExecutor(max_workers=5) as executor:
        futures = {
            executor.submit(extract_id_data, card): card
            for card in id_cards
        }
        
        for future in as_completed(futures):
            card_path = futures[future]
            try:
                data = future.result()
                if data:
                    results.append(data)
                    print(f"✅ Processed: {card_path}")
                else:
                    print(f"❌ Failed: {card_path}")
            except Exception as e:
                print(f"❌ Error processing {card_path}: {e}")
    
    return results

# Usage
students = process_id_cards_batch('id_cards/')
print(f"\nProcessed {len(students)} ID cards")

# Save to CSV
import csv
with open('students.csv', 'w', newline='') as f:
    if students:
        writer = csv.DictWriter(f, fieldnames=students[0].keys())
        writer.writeheader()
        writer.writerows(students)
```

## Response Structure

### Full Response Example

```json
{
  "success": true,
  "idCard": {
    "rawText": "UNIVERSITY ID CARD\nStudent ID: 26-4-3552\nName: John Michael Doe\nDepartment: Computer Science\nYear: 2026\nDate of Birth: 01/15/2004\nEmail: john.doe@university.edu\nPhone: +1-555-123-4567\nAddress: 123 Main Street, Springfield",
    "parsedData": {
      "studentId": "2643552",
      "name": "John Michael Doe",
      "department": "Computer Science",
      "year": "2026",
      "dateOfBirth": "01/15/2004",
      "email": "john.doe@university.edu",
      "phone": "+15551234567",
      "address": "123 Main Street, Springfield"
    },
    "allLines": [
      {
        "text": "UNIVERSITY ID CARD",
        "bounds": {"left": 120, "top": 30, "width": 250, "height": 35}
      },
      {
        "text": "Student ID: 26-4-3552",
        "bounds": {"left": 200, "top": 100, "width": 180, "height": 25}
      },
      {
        "text": "Name: John Michael Doe",
        "bounds": {"left": 200, "top": 130, "width": 220, "height": 25}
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

## Error Handling

### Common Errors

```python
def safe_analyze_id(id_card_path, live_face_path=None):
    """Analyze ID with comprehensive error handling"""
    
    try:
        files = {"id_card": open(id_card_path, 'rb')}
        
        if live_face_path:
            files["live_face"] = open(live_face_path, 'rb')
        
        response = requests.post(
            "http://localhost:8080/api/v1/analyze-id",
            headers={"X-API-Key": "your-api-key"},
            files=files,
            timeout=30
        )
        
        # Close files
        for f in files.values():
            f.close()
        
        if response.status_code == 401:
            return {'error': 'Invalid API key'}
        
        if response.status_code == 400:
            return {'error': 'Invalid request or bad image'}
        
        result = response.json()
        
        # Check if OCR failed
        if not result.get('success'):
            return {'error': result.get('message', 'Analysis failed')}
        
        # Check if photo extraction failed
        if not result['idCard'].get('photoExtracted'):
            print("⚠️  Warning: Could not extract photo from ID card")
        
        # Check if face comparison failed
        if live_face_path and 'faceComparison' in result:
            if 'error' in result['faceComparison']:
                print(f"⚠️  Warning: {result['faceComparison']['error']}")
        
        return result
        
    except requests.exceptions.Timeout:
        return {'error': 'Request timeout'}
    except requests.exceptions.ConnectionError:
        return {'error': 'Cannot connect to API'}
    except FileNotFoundError:
        return {'error': 'Image file not found'}
    except Exception as e:
        return {'error': f'Unexpected error: {e}'}
```

## Best Practices

### Image Quality

For best OCR results:

1. **Resolution**: Minimum 1200x800 pixels
2. **Lighting**: Even, no shadows or glare
3. **Angle**: Straight-on, no perspective distortion
4. **Focus**: Sharp, not blurry
5. **Format**: JPG or PNG
6. **Size**: Under 2MB

### Photo Extraction

For successful photo extraction:

1. **Face visible**: ID photo must show clear face
2. **No obstruction**: No glare or shadows on photo
3. **Standard layout**: Photo should be in typical ID card position
4. **Good contrast**: Photo should be distinguishable from background

### Face Comparison

For accurate face comparison:

1. **Live face quality**: Clear, well-lit selfie
2. **Similar angle**: Face same angle as ID photo
3. **No accessories**: Remove glasses, hats if not in ID photo
4. **Neutral expression**: Similar to ID photo expression

## Performance

- **OCR Processing**: ~300-600ms
- **Photo Extraction**: ~200-400ms
- **Face Comparison**: ~100-200ms
- **Total**: ~600-1200ms per request

## Security Considerations

1. **Temporary files**: ID photos are automatically deleted after comparison
2. **No storage**: Raw images are not stored permanently
3. **API key required**: All requests must be authenticated
4. **Rate limiting**: Implement rate limiting in production
5. **HTTPS only**: Use HTTPS in production environments

## Troubleshooting

### "No face detected in ID card"

- Ensure ID card photo is visible and clear
- Check for glare or shadows on the photo area
- Try better lighting or higher resolution image

### "OCR failed"

- Check image quality and resolution
- Ensure text is readable and not blurred
- Try better lighting or contrast

### "Face comparison failed"

- Verify both images contain clear faces
- Check that faces are properly aligned
- Ensure adequate lighting in both images

### Low similarity scores

- Use higher quality images
- Ensure similar angles and expressions
- Remove accessories if not in ID photo
- Check lighting conditions

## Integration Checklist

- [ ] API key configured
- [ ] Image quality validation implemented
- [ ] Error handling in place
- [ ] Timeout handling configured
- [ ] Results stored in database
- [ ] Logging enabled
- [ ] Testing with sample IDs completed
- [ ] Production deployment tested

## Support

For issues or questions:
- Check error messages and response codes
- Review image quality requirements
- Test with high-quality sample images
- Enable debug logging for detailed information
