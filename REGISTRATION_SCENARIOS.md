# Registration Scenarios - Quick Reference

## Overview

This document provides a quick reference for different student registration scenarios with ID and face verification.

## Scenario Comparison

| Scenario | ID Verification | Face Verification | Liveness Check | Duplicate Check | Best For |
|----------|----------------|-------------------|----------------|-----------------|----------|
| **Simple Registration** | ❌ | ✅ | ❌ | ❌ | Testing, known students |
| **Verified Registration** | ✅ | ✅ | ❌ | ✅ | Standard onboarding |
| **Liveness Registration** | ✅ | ✅ | ✅ | ✅ | High-security environments |
| **Portal Registration** | ✅ | ✅ | ❌ | ✅ | Production systems |

## Quick Implementation Guide

### 1. Simple Registration (No ID Verification)

**When to use**: You already have the student ID and just need to register face data.

```python
# Just register with known ID
register_student(
    student_data={'id': '2650001', 'name': 'John', ...},
    face_images=['face1.jpg', 'face2.jpg']
)
```

**Pros**: Fast, simple
**Cons**: No identity verification, risk of fraud

---

### 2. Verified Registration (ID + Face Match)

**When to use**: Standard student onboarding where you need to verify ID matches face.

```python
# Verify ID matches face before registration
verified_registration(
    id_card_path='id_card.jpg',
    face_images=['face1.jpg', 'face2.jpg'],
    student_data={'name': 'John', 'department': 'CS', ...}
)
```

**Workflow**:
1. Scan ID card → Extract student ID
2. Verify face matches ID photo
3. Check if already registered
4. Register if new

**Pros**: Prevents duplicate registrations, verifies identity
**Cons**: Requires ID card image

---

### 3. Liveness Registration (Anti-Spoofing)

**When to use**: High-security environments where you need to prevent photo/video spoofing.

```python
# Verify with liveness detection
register_with_liveness(
    id_card_path='id_card.jpg',
    face_images=['face1.jpg', 'face2.jpg'],
    liveness_images=['left.jpg', 'center.jpg', 'right.jpg'],
    student_data={'name': 'John', ...}
)
```

**Workflow**:
1. Scan ID card
2. Verify face with liveness check (head movement)
3. Check liveness score > 0.5
4. Register if passed

**Pros**: Prevents spoofing attacks
**Cons**: Requires multiple images, more complex

---

### 4. Complete Portal Registration

**When to use**: Production registration portal with full validation.

```python
# Full registration with all checks
portal = StudentRegistrationPortal(api_url, api_key)
portal.register_new_student(
    id_card_path='id_card.jpg',
    face_images=['face1.jpg', 'face2.jpg', 'face3.jpg'],
    student_data={'name': 'John', 'email': 'john@edu', ...}
)
```

**Workflow**:
1. Validate all inputs (files exist, email format, etc.)
2. Scan ID card
3. Check for existing registration
4. Verify face matches ID
5. Check image quality
6. Register student
7. Send confirmation email

**Pros**: Complete validation, production-ready
**Cons**: More complex, requires more setup

---

## Decision Tree

```
Do you have the student ID already?
├─ YES → Use Simple Registration (Scenario 3)
└─ NO → Need to extract from ID card
    │
    Do you need to prevent duplicate registrations?
    ├─ NO → Use Simple Registration
    └─ YES → Need ID verification
        │
        Is this a high-security environment?
        ├─ NO → Use Verified Registration (Scenario 4)
        └─ YES → Need liveness detection
            │
            Is this for production?
            ├─ NO → Use Liveness Registration (Scenario 6)
            └─ YES → Use Complete Portal (Scenario 7)
```

## Code Examples

### Python - Verified Registration

```python
def verified_registration(id_card_path, face_images, student_data):
    # 1. Scan ID
    scan_result = scan_id(id_card_path)
    student_id = scan_result['studentId']
    
    # 2. Verify face matches ID
    verify_result = verify_student(id_card_path, face_images[0])
    
    # 3. Check if already registered
    if verify_result['success'] and verify_result['verified']:
        return {'error': 'ALREADY_REGISTERED'}
    
    # 4. Register
    return register_student(student_id, face_images, student_data)
```

### Node.js - Verified Registration

```javascript
async function verifiedRegistration(idCardPath, faceImages, studentData) {
    // 1. Scan ID
    const scanResult = await scanId(idCardPath);
    const studentId = scanResult.studentId;
    
    // 2. Verify face matches ID
    const verifyResult = await verifyStudent(idCardPath, faceImages[0]);
    
    // 3. Check if already registered
    if (verifyResult.success && verifyResult.verified) {
        return { error: 'ALREADY_REGISTERED' };
    }
    
    // 4. Register
    return await registerStudent(studentId, faceImages, studentData);
}
```

## Error Handling

### Common Errors During Registration

| Error | Cause | Solution |
|-------|-------|----------|
| `ID_SCAN_FAILED` | Cannot read ID card | Better lighting, clearer image |
| `ALREADY_REGISTERED` | Student exists | Check existing record |
| `FACE_NOT_DETECTED` | No face in image | Ensure face is visible |
| `MULTIPLE_FACES` | Multiple people | One person only |
| `LIVENESS_FAILED` | Insufficient movement | Capture more angles |
| `POOR_IMAGE_QUALITY` | Low resolution | Use higher quality images |

### Example Error Handling

```python
result = verified_registration(id_card, faces, data)

if not result['success']:
    error = result['error']
    
    if error == 'ALREADY_REGISTERED':
        print(f"Student already exists: {result['student']['name']}")
        # Offer to update instead
        
    elif error == 'ID_SCAN_FAILED':
        print("Could not read ID card. Please:")
        print("  • Ensure good lighting")
        print("  • Hold card steady")
        print("  • Avoid glare")
        
    elif error == 'FACE_NOT_DETECTED':
        print("No face detected. Please:")
        print("  • Face the camera directly")
        print("  • Remove glasses/mask")
        print("  • Ensure good lighting")
```

## Best Practices

### Image Requirements

**ID Card Images**:
- Format: JPG, PNG
- Resolution: Min 800x600
- Size: Max 2MB
- Lighting: Even, no glare
- Angle: Straight-on, no tilt

**Face Images**:
- Format: JPG, PNG
- Resolution: Min 400x400
- Size: Max 2MB per image
- Count: 2-5 images recommended
- Lighting: Even, front-lit
- Expression: Neutral
- Background: Plain preferred

### Security Recommendations

1. **Always verify ID matches face** for new registrations
2. **Check for duplicates** before registering
3. **Use liveness detection** for high-security scenarios
4. **Validate email addresses** and send confirmations
5. **Log all registration attempts** for audit trail
6. **Rate limit** registration endpoints
7. **Require strong API keys** with register permission

### Performance Tips

1. **Resize images** before upload (max 1024x1024)
2. **Compress images** to reduce bandwidth
3. **Use async processing** for bulk registrations
4. **Cache validation results** temporarily
5. **Implement retry logic** for network failures

## Testing

### Test Data

Use the provided test students for development:

```python
test_students = [
    {'id': '2643552', 'name': 'Test'},
    {'id': '2648510', 'name': 'Dwight'},
    {'id': '2649357', 'name': 'Victor'}
]
```

### Test Scenarios

```python
# Test 1: Successful registration
result = verified_registration('new_id.jpg', ['face.jpg'], data)
assert result['success'] == True

# Test 2: Duplicate registration
result = verified_registration('existing_id.jpg', ['face.jpg'], data)
assert result['error'] == 'ALREADY_REGISTERED'

# Test 3: Invalid ID card
result = verified_registration('blank.jpg', ['face.jpg'], data)
assert result['error'] == 'ID_SCAN_FAILED'

# Test 4: No face detected
result = verified_registration('id.jpg', ['no_face.jpg'], data)
assert result['error'] == 'FACE_NOT_DETECTED'
```

## Integration Checklist

- [ ] API key generated and secured
- [ ] Image validation implemented
- [ ] Duplicate check enabled
- [ ] Error handling in place
- [ ] Confirmation emails configured
- [ ] Logging enabled
- [ ] Rate limiting configured
- [ ] Testing completed
- [ ] Documentation updated
- [ ] Monitoring setup

## Support

For detailed implementation examples, see:
- **INTEGRATION_GUIDE.md** - Complete integration guide
- **README.md** - API documentation
- **examples/** - Working code examples

For issues:
- Check error messages and codes
- Review image requirements
- Test with provided test students
- Enable debug logging
