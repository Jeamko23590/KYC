# PhilSys & Valid ID Verification Guide

Complete guide for verifying Philippine Identification System (PhilSys) and other valid IDs.

## Supported ID Types

The API supports verification for various Philippine valid IDs:

| ID Type | Format | Example | Field Name |
|---------|--------|---------|------------|
| **PhilSys** | 1234-5678-9012-3 | 1234567890123 | `philsys` |
| **Driver's License** | N12-34-567890 | N1234567890 | `drivers_license` |
| **Passport** | P1234567 | P1234567 | `passport` |
| **SSS** | 12-3456789-0 | 1234567890 | `sss` |
| **UMID** | 1234-5678901-2 | 12345678901 | `umid` |
| **Postal ID** | Various | Various | `postal_id` |
| **Voter's ID** | Various | Various | `voters_id` |
| **PRC ID** | 1234567 | 1234567 | `prc_id` |

## PhilSys ID Structure

### PhilSys Number (PSN)
- **Format**: 1234-5678-9012-3 (13 digits with dashes)
- **Without dashes**: 1234567890123
- **Components**:
  - First 4 digits: Registration sequence
  - Next 4 digits: Birth date code
  - Next 4 digits: Random number
  - Last digit: Check digit

### Information on PhilSys ID

The PhilSys ID card contains:
- Full Name
- PSN (PhilSys Number)
- Date of Birth
- Sex
- Address
- Photo
- Signature
- QR Code

## API Usage

### 1. Verify PhilSys ID

```python
import requests

API_URL = "http://localhost:8080/api/v1"
API_KEY = "your-api-key-here"

def verify_philsys_id(id_card_path, live_face_path):
    """Verify PhilSys ID with face matching"""
    
    with open(id_card_path, 'rb') as id_img, \
         open(live_face_path, 'rb') as face_img:
        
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
        # Extract PhilSys data
        data = result['idCard']['parsedData']
        
        print(f"PhilSys Number: {data.get('philsysNumber')}")
        print(f"Name: {data.get('name')}")
        print(f"Date of Birth: {data.get('dateOfBirth')}")
        print(f"Sex: {data.get('sex')}")
        print(f"Address: {data.get('address')}")
        
        # Check face match
        if 'faceComparison' in result:
            comparison = result['faceComparison']
            if comparison['matched']:
                print(f"\n✅ Identity Verified!")
                print(f"   Similarity: {comparison['similarity']:.2%}")
                return True
            else:
                print(f"\n❌ Face Mismatch!")
                print(f"   Similarity: {comparison['similarity']:.2%}")
                return False
    
    return False

# Usage
verified = verify_philsys_id('philsys_card.jpg', 'selfie.jpg')
```

### 2. Register Person with PhilSys ID

```python
def register_with_philsys(id_card_path, face_images):
    """Register person using PhilSys ID"""
    
    # Step 1: Extract data from PhilSys card
    with open(id_card_path, 'rb') as img:
        scan_result = requests.post(
            f"{API_URL}/analyze-id",
            headers={"X-API-Key": API_KEY},
            files={"id_card": img}
        ).json()
    
    if not scan_result['success']:
        return {'error': 'Failed to read PhilSys ID'}
    
    data = scan_result['idCard']['parsedData']
    
    # Step 2: Register person
    files = {
        'face_images': [open(img, 'rb') for img in face_images]
    }
    
    person_data = {
        'person_id': data.get('philsysNumber'),
        'name': data.get('name'),
        'date_of_birth': data.get('dateOfBirth'),
        'address': data.get('address'),
        'id_type': 'philsys',
        'sex': data.get('sex'),
        'email': input("Enter email: "),
        'phone': input("Enter phone: ")
    }
    
    response = requests.post(
        f"{API_URL}/register",
        headers={"X-API-Key": API_KEY},
        files=files,
        data=person_data
    )
    
    # Close files
    for f in files['face_images']:
        f.close()
    
    return response.json()

# Usage
result = register_with_philsys(
    'philsys_card.jpg',
    ['face1.jpg', 'face2.jpg', 'face3.jpg']
)
```

### 3. Verify Multiple ID Types

```python
def verify_any_valid_id(id_card_path, live_face_path):
    """Verify any supported Philippine valid ID"""
    
    with open(id_card_path, 'rb') as id_img, \
         open(live_face_path, 'rb') as face_img:
        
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
        data = result['idCard']['parsedData']
        
        # Detect ID type
        id_type = detect_id_type(data)
        
        print(f"ID Type: {id_type}")
        print(f"ID Number: {get_id_number(data, id_type)}")
        print(f"Name: {data.get('name')}")
        
        # Verify face
        if result.get('faceComparison', {}).get('matched'):
            print("✅ Identity Verified")
            return {
                'verified': True,
                'id_type': id_type,
                'data': data
            }
    
    return {'verified': False}

def detect_id_type(data):
    """Detect ID type from extracted data"""
    if 'philsysNumber' in data or len(data.get('id', '')) == 13:
        return 'PhilSys'
    elif data.get('id', '').startswith('N'):
        return "Driver's License"
    elif data.get('id', '').startswith('P'):
        return 'Passport'
    elif '-' in data.get('id', '') and len(data.get('id', '').replace('-', '')) == 10:
        return 'SSS'
    else:
        return 'Unknown'

def get_id_number(data, id_type):
    """Extract ID number based on type"""
    if id_type == 'PhilSys':
        return data.get('philsysNumber') or data.get('id')
    else:
        return data.get('id')
```

## OCR Extraction for PhilSys

The API automatically extracts these fields from PhilSys ID:

```json
{
  "philsysNumber": "1234567890123",
  "displayId": "1234-5678-9012-3",
  "name": "JUAN DELA CRUZ",
  "dateOfBirth": "01/15/1990",
  "sex": "Male",
  "address": "123 Main Street, Barangay Sample, Manila City, Metro Manila",
  "nationality": "Filipino",
  "civilStatus": "Single"
}
```

## Use Cases

### Use Case 1: Government Service Verification

```python
class GovernmentServiceVerification:
    """Verify citizens for government services"""
    
    def verify_citizen(self, philsys_card, selfie):
        """Verify citizen identity for service access"""
        
        result = verify_philsys_id(philsys_card, selfie)
        
        if result:
            # Grant access to service
            self.log_access(result['data'])
            return {
                'access_granted': True,
                'service': 'Government Portal',
                'timestamp': datetime.now()
            }
        else:
            return {'access_granted': False}
```

### Use Case 2: Banking KYC

```python
class BankingKYC:
    """Know Your Customer verification for banking"""
    
    def verify_customer(self, id_card, selfie):
        """Verify customer identity for account opening"""
        
        # Verify ID
        result = verify_any_valid_id(id_card, selfie)
        
        if result['verified']:
            # Create customer profile
            customer = {
                'id_number': result['data'].get('philsysNumber'),
                'name': result['data'].get('name'),
                'dob': result['data'].get('dateOfBirth'),
                'address': result['data'].get('address'),
                'id_type': result['id_type'],
                'verified_at': datetime.now(),
                'kyc_status': 'VERIFIED'
            }
            
            return customer
        
        return None
```

### Use Case 3: Healthcare Registration

```python
class HealthcareRegistration:
    """Patient registration with ID verification"""
    
    def register_patient(self, philsys_card, selfie):
        """Register patient with PhilSys verification"""
        
        # Verify identity
        result = verify_philsys_id(philsys_card, selfie)
        
        if result:
            # Create patient record
            patient = {
                'philsys_number': result['data']['philsysNumber'],
                'full_name': result['data']['name'],
                'date_of_birth': result['data']['dateOfBirth'],
                'sex': result['data']['sex'],
                'address': result['data']['address'],
                'registered_at': datetime.now()
            }
            
            # Save to hospital database
            self.save_patient(patient)
            
            return {
                'success': True,
                'patient_id': self.generate_patient_id(),
                'message': 'Patient registered successfully'
            }
        
        return {'success': False, 'message': 'Identity verification failed'}
```

### Use Case 4: Voting System

```python
class VotingSystem:
    """Voter verification system"""
    
    def verify_voter(self, id_card, selfie):
        """Verify voter identity before voting"""
        
        result = verify_any_valid_id(id_card, selfie)
        
        if result['verified']:
            # Check if already voted
            if self.has_voted(result['data']['id']):
                return {
                    'can_vote': False,
                    'reason': 'Already voted'
                }
            
            # Allow voting
            return {
                'can_vote': True,
                'voter_name': result['data']['name'],
                'voter_id': result['data']['id']
            }
        
        return {
            'can_vote': False,
            'reason': 'Identity verification failed'
        }
```

## Best Practices

### 1. Image Quality for PhilSys Cards

```python
def validate_philsys_image(image_path):
    """Validate PhilSys card image quality"""
    
    from PIL import Image
    
    img = Image.open(image_path)
    
    checks = {
        'resolution': img.width >= 1200 and img.height >= 800,
        'aspect_ratio': 1.3 <= (img.width / img.height) <= 1.7,
        'file_size': os.path.getsize(image_path) < 5 * 1024 * 1024,
        'format': img.format in ['JPEG', 'PNG']
    }
    
    if all(checks.values()):
        return {'valid': True}
    else:
        return {
            'valid': False,
            'issues': [k for k, v in checks.items() if not v]
        }
```

### 2. Privacy Compliance

```python
def verify_with_consent(id_card, selfie, consent_given):
    """Verify only with explicit consent"""
    
    if not consent_given:
        return {
            'error': 'CONSENT_REQUIRED',
            'message': 'User consent required for biometric verification'
        }
    
    # Log consent
    log_consent(datetime.now(), 'biometric_verification')
    
    # Proceed with verification
    return verify_philsys_id(id_card, selfie)
```

### 3. Error Handling

```python
def safe_verify(id_card, selfie):
    """Verify with comprehensive error handling"""
    
    try:
        # Validate images
        if not os.path.exists(id_card):
            return {'error': 'ID card image not found'}
        
        if not os.path.exists(selfie):
            return {'error': 'Selfie image not found'}
        
        # Verify
        result = verify_philsys_id(id_card, selfie)
        
        return result
        
    except requests.exceptions.Timeout:
        return {'error': 'Request timeout - please try again'}
    except requests.exceptions.ConnectionError:
        return {'error': 'Cannot connect to verification service'}
    except Exception as e:
        return {'error': f'Verification failed: {str(e)}'}
```

## Security Considerations

1. **Data Protection**: PhilSys data is sensitive - encrypt in transit and at rest
2. **Access Control**: Restrict API access with strong authentication
3. **Audit Trail**: Log all verification attempts
4. **Consent**: Always get explicit consent before biometric processing
5. **Retention**: Delete images after processing (default behavior)
6. **Compliance**: Follow Data Privacy Act of 2012 (RA 10173)

## Compliance

### Data Privacy Act (Philippines)

```python
class DataPrivacyCompliance:
    """Ensure compliance with Philippine Data Privacy Act"""
    
    def process_with_compliance(self, id_card, selfie, purpose):
        """Process with DPA compliance"""
        
        # 1. Get consent
        consent = self.get_user_consent(purpose)
        if not consent:
            return {'error': 'Consent required'}
        
        # 2. Process
        result = verify_philsys_id(id_card, selfie)
        
        # 3. Log processing
        self.log_processing({
            'purpose': purpose,
            'timestamp': datetime.now(),
            'consent_id': consent['id']
        })
        
        # 4. Images auto-deleted by API
        
        return result
```

## Testing

### Test Data

```python
# Sample PhilSys numbers for testing
TEST_PHILSYS_IDS = [
    '1234567890123',  # Juan Dela Cruz
    '9876543210987',  # Maria Santos
    '5555666677778',  # Pedro Reyes
]

# Test with sample data
def test_philsys_verification():
    result = verify_philsys_id(
        'test_data/philsys_sample.jpg',
        'test_data/face_sample.jpg'
    )
    
    assert result['success'] == True
    assert 'philsysNumber' in result['data']
    assert len(result['data']['philsysNumber']) == 13
```

## Summary

- ✅ Supports PhilSys and other Philippine valid IDs
- ✅ Extracts all text data from ID cards
- ✅ Compares live face with ID photo
- ✅ Privacy-first (images deleted after processing)
- ✅ DPA compliant with proper consent
- ✅ Suitable for government, banking, healthcare, and more

For more information, see:
- [ID_ANALYSIS_GUIDE.md](ID_ANALYSIS_GUIDE.md) - Technical details
- [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) - Integration examples
- [STORAGE_OPTIONS.md](STORAGE_OPTIONS.md) - Data storage options
