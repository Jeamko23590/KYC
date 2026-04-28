# Storage Options - What Gets Stored?

Quick reference guide explaining what the API stores and your options.

## Default Behavior (Privacy-First)

### ❌ NOT Stored by Default

- Raw images
- Videos
- Face photos
- ID card images
- Temporary files

### ✅ Stored by Default

- Face embeddings (mathematical vectors, NOT images)
- Student metadata (name, ID, department, email)
- Verification logs (optional, timestamps only)

## How It Works

```
┌─────────────────────────────────────────────────────────┐
│                    Standard Flow                         │
└─────────────────────────────────────────────────────────┘

Upload Image
    ↓
Process & Detect Face
    ↓
Extract Embedding (128-512 numbers)
    ↓
Store Embedding in Database
    ↓
DELETE Original Image ✓
```

### What is a Face Embedding?

A face embedding is a mathematical representation of a face:

```
Original Image: 📷 (2MB JPEG file)
                ↓
Face Embedding: [0.234, -0.891, 0.456, ..., 0.123]
                (512 numbers, ~2KB)
```

**You CANNOT reconstruct the original image from an embedding.**

## Storage Options

### Option 1: No Storage (Default) ✅ Recommended

**What happens:**
- Images processed in memory
- Embeddings extracted
- Original images deleted immediately
- Only embeddings stored

**Best for:**
- Privacy-sensitive applications
- GDPR compliance
- Minimal storage requirements
- Standard verification use cases

**Example:**
```python
# Standard verification - no images stored
verify_student('id_card.jpg', 'face.jpg')
# Images deleted after processing
```

### Option 2: Dataset Storage (Optional)

**What happens:**
- Images/videos stored in organized dataset
- Used for training and improvement
- Requires explicit API call
- Separate from verification flow

**Best for:**
- Building training datasets
- Improving recognition accuracy
- Audit trails and compliance
- Research and development

**Example:**
```python
# Explicitly store in dataset
store_in_dataset(
    student_id='2643552',
    images=['face1.jpg', 'face2.jpg'],
    purpose='training'
)
```

### Option 3: Temporary Storage (Audit Trail)

**What happens:**
- Images stored temporarily (e.g., 30 days)
- Automatic cleanup after retention period
- Used for dispute resolution
- Configurable retention policy

**Best for:**
- Compliance requirements
- Dispute resolution
- Security audits
- Legal requirements

**Example:**
```python
# Store with retention policy
verify_with_audit_trail(
    'id_card.jpg',
    'face.jpg',
    retention_days=30
)
```

## Comparison Table

| Feature | No Storage | Dataset Storage | Temporary Storage |
|---------|-----------|-----------------|-------------------|
| **Privacy** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Storage Used** | Minimal (~2KB) | High (MBs-GBs) | Medium |
| **GDPR Compliant** | ✅ Yes | ⚠️ Requires consent | ✅ With policy |
| **Training Data** | ❌ No | ✅ Yes | ❌ No |
| **Audit Trail** | ⚠️ Limited | ✅ Full | ✅ Temporary |
| **Performance** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ |
| **Setup Complexity** | Easy | Medium | Medium |

## Configuration

### Enable Dataset Storage

```bash
# Set environment variable
export ENABLE_DATASET_STORAGE=true
export DATASET_PATH=/path/to/dataset

# Or in .env file
ENABLE_DATASET_STORAGE=true
DATASET_PATH=/data/face_dataset
```

### Enable Temporary Storage

```bash
# Set retention policy
export ENABLE_TEMP_STORAGE=true
export RETENTION_DAYS=30
export TEMP_STORAGE_PATH=/path/to/temp
```

### Disable All Storage (Default)

```bash
# No configuration needed - this is the default
# Or explicitly disable
export ENABLE_DATASET_STORAGE=false
export ENABLE_TEMP_STORAGE=false
```

## Decision Tree

```
Do you need to store images/videos?
│
├─ NO (Most cases)
│  └─ Use default (no storage)
│     ✅ Privacy-first
│     ✅ GDPR compliant
│     ✅ Minimal storage
│
└─ YES
   │
   ├─ For training/improvement?
   │  └─ Use Dataset Storage
   │     ⚠️ Requires user consent
   │     ⚠️ Implement data deletion
   │
   └─ For compliance/audit?
      └─ Use Temporary Storage
         ✅ Auto-cleanup
         ✅ Retention policy
```

## Privacy & Compliance

### GDPR Requirements

If you store images:

1. **Consent**: Get explicit user consent
2. **Purpose**: Clearly state why you're storing
3. **Retention**: Define retention period
4. **Deletion**: Support data deletion requests
5. **Access**: Allow users to access their data
6. **Security**: Encrypt stored data

### Example Consent Form

```
We need to store your facial images for:
☐ Improving recognition accuracy (training)
☐ Security audit trail (30 days retention)
☐ Compliance requirements

Your images will be:
• Stored securely and encrypted
• Deleted after [retention period]
• Never shared with third parties
• Accessible to you upon request

You can request deletion at any time.

[ ] I consent to image storage
```

## Code Examples

### Default (No Storage)

```python
# Standard verification - nothing stored
result = requests.post(
    'http://localhost:8080/api/v1/verify',
    headers={'X-API-Key': api_key},
    files={
        'id_image': open('id.jpg', 'rb'),
        'face_image': open('face.jpg', 'rb')
    }
)
# Images automatically deleted after processing
```

### With Dataset Storage

```python
# First verify
verify_result = verify_student('id.jpg', 'face.jpg')

# Then explicitly store if needed
if verify_result['verified'] and user_consented:
    store_result = requests.post(
        'http://localhost:8080/api/v1/dataset/store',
        headers={'X-API-Key': api_key},
        files={'images': open('face.jpg', 'rb')},
        data={'student_id': student_id}
    )
```

### With Temporary Storage

```python
# Verify with audit trail
result = requests.post(
    'http://localhost:8080/api/v1/verify',
    headers={'X-API-Key': api_key},
    files={
        'id_image': open('id.jpg', 'rb'),
        'face_image': open('face.jpg', 'rb')
    },
    data={'store_audit': 'true', 'retention_days': 30}
)
```

## Storage Costs

### Typical Storage Requirements

**Per Student (No Storage):**
- Face embedding: ~2KB
- Metadata: ~1KB
- Total: ~3KB per student

**Per Student (Dataset Storage):**
- 5 face images: ~10MB
- 1 video session (30 frames): ~15MB
- Metadata: ~1KB
- Total: ~25MB per student

**Example Costs:**

| Students | No Storage | Dataset Storage |
|----------|-----------|-----------------|
| 100 | 300KB | 2.5GB |
| 1,000 | 3MB | 25GB |
| 10,000 | 30MB | 250GB |
| 100,000 | 300MB | 2.5TB |

## Recommendations

### For Most Applications ✅

Use **No Storage** (default):
- Privacy-first approach
- GDPR compliant out of the box
- Minimal storage costs
- Fast performance
- No cleanup needed

### For Training/Research

Use **Dataset Storage**:
- Get explicit user consent
- Implement data deletion
- Regular cleanup
- Secure storage
- Clear retention policy

### For Compliance

Use **Temporary Storage**:
- Define retention period
- Automatic cleanup
- Audit trail available
- Balance privacy and compliance

## FAQ

**Q: Can I reconstruct images from embeddings?**
A: No, embeddings are one-way transformations.

**Q: Are embeddings considered personal data?**
A: Yes, under GDPR they are biometric data.

**Q: Do I need consent to store embeddings?**
A: Yes, for biometric identification purposes.

**Q: How long should I retain data?**
A: Only as long as necessary for the stated purpose.

**Q: Can users request data deletion?**
A: Yes, you must support deletion requests.

**Q: Is the default setup GDPR compliant?**
A: Yes, with proper consent and privacy policy.

## Summary

**Default = No Storage** ✅
- Images deleted immediately
- Only embeddings stored
- Privacy-first
- Recommended for most use cases

**Dataset Storage = Optional** ⚠️
- Requires explicit API call
- Needs user consent
- For training purposes only

**Choose based on your needs, not defaults!**
