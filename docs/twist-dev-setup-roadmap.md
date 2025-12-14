# Twist ERP Mobile App — Complete Development Setup & Weekly Breakdown

## PART 1: ENVIRONMENT SETUP (Before Week 0)

### 1.1 Backend Setup (Django)

**Prerequisites**:
- Python 3.10+
- PostgreSQL (or your existing DB)
- Redis (for Celery)
- pip/poetry

**Installation Steps**:

```bash
# 1. Create project structure
mkdir twist_erp_backend
cd twist_erp_backend

# 2. Virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# 3. Install dependencies
pip install django==4.2.8
pip install djangorestframework==3.14.0
pip install djangorestframework-simplejwt==5.3.2
pip install django-cors-headers==4.3.1
pip install celery==5.3.4
pip install redis==5.0.1
pip install pillow==10.1.0  # For image processing
pip install pytesseract==0.3.10  # For OCR (Phase 2)
pip install psycopg2-binary==2.9.9  # PostgreSQL
pip install pytest==7.4.3
pip install pytest-django==4.7.0

# 4. Django project setup
django-admin startproject twist_erp .
python manage.py startapp capture
python manage.py startapp api

# 5. Create .env file
cat > .env << EOF
DEBUG=False
SECRET_KEY=your-secret-key-here
DATABASE_URL=postgresql://user:password@localhost:5432/twist_erp
REDIS_URL=redis://localhost:6379/0
OCR_PROVIDER=tesseract  # or google_vision, azure
S3_BUCKET=twist-erp-docs
S3_REGION=us-east-1
EOF

# 6. Run migrations
python manage.py makemigrations
python manage.py migrate

# 7. Create superuser
python manage.py createsuperuser

# 8. Test
python manage.py runserver
```

**settings.py additions**:

```python
# Add to INSTALLED_APPS
INSTALLED_APPS = [
    'rest_framework',
    'corsheaders',
    'capture',
    'api',
    # ...
]

# JWT Configuration
REST_FRAMEWORK = {
    'DEFAULT_AUTHENTICATION_CLASSES': (
        'rest_framework_simplejwt.authentication.JWTAuthentication',
    ),
}

from datetime import timedelta

SIMPLE_JWT = {
    'ACCESS_TOKEN_LIFETIME': timedelta(minutes=15),
    'REFRESH_TOKEN_LIFETIME': timedelta(days=7),
    'ALGORITHM': 'HS256',
}

# CORS
CORS_ALLOWED_ORIGINS = [
    'http://localhost:3000',
    'https://erp.example.com',
]

# Celery
CELERY_BROKER_URL = 'redis://localhost:6379/0'
CELERY_RESULT_BACKEND = 'redis://localhost:6379/0'
CELERY_ACCEPT_CONTENT = ['json']
```

### 1.2 Mobile Setup (Flutter)

**Prerequisites**:
- Flutter 3.16+ (from flutter.dev)
- Android SDK 21+ or iOS 12+
- VS Code or Android Studio
- Xcode (for iOS on macOS)

**Installation Steps**:

```bash
# 1. Create project
flutter create twist_mobile
cd twist_mobile

# 2. Add dependencies (copy pubspec.yaml from provided code)
# Then run:
flutter pub get

# 3. Generate code from annotations
# (for Retrofit, Riverpod, Freezed)
flutter pub run build_runner build --delete-conflicting-outputs

# 4. Test app runs
flutter run

# 5. (Optional) Set up device-bound token refresh
# Ensure flutter_secure_storage is configured:
# - iOS: Already supported
# - Android: Add to android/app/src/main/AndroidManifest.xml:
#   <uses-permission android:name="android.permission.USE_FINGERPRINT" />
```

### 1.3 Local Development Infrastructure

**Option A: Docker Compose (Recommended)**

```yaml
# docker-compose.yml
version: '3.8'

services:
  postgres:
    image: postgres:15
    environment:
      POSTGRES_DB: twist_erp
      POSTGRES_USER: twist
      POSTGRES_PASSWORD: secure-password
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"

  minio:  # For S3-compatible storage
    image: minio/minio
    environment:
      MINIO_ROOT_USER: minioadmin
      MINIO_ROOT_PASSWORD: minioadmin
    ports:
      - "9000:9000"
      - "9001:9001"
    command: server /data --console-address ":9001"
    volumes:
      - minio_data:/data

  celery:
    build: .
    command: celery -A twist_erp worker -l info
    depends_on:
      - redis
    environment:
      REDIS_URL: redis://redis:6379/0

volumes:
  postgres_data:
  minio_data:
```

**Run with**:
```bash
docker-compose up -d
```

---

## PART 2: DETAILED WEEK-BY-WEEK BREAKDOWN

### **Week 0: Foundation (Days 1–5)**

**Goals**:
- Django project scaffolding complete
- Basic auth endpoints working
- Mobile project created + dependency resolution

**Backend Tasks**:
1. ✅ Django project + apps created
2. ✅ Models defined (User, Company, Unit, Device, CaptureSession)
3. ✅ Database migrations applied
4. ✅ Auth endpoints (login, refresh, logout) implemented
5. ✅ Serializers for auth requests/responses
6. ✅ Unit tests for auth service
7. ✅ CORS configured for mobile dev

**Mobile Tasks**:
1. ✅ Flutter project created
2. ✅ pubspec.yaml configured + dependencies resolved
3. ✅ API client generated (Dio + Retrofit)
4. ✅ Secure storage configured
5. ✅ Auth service implemented
6. ✅ LoginScreen skeleton

**Deliverable**: 
- Test auth endpoint: `POST /api/v1/auth/login`
- Mobile can login and receive JWT tokens

**Checklist**:
```
- [ ] Django dev server running on localhost:8000
- [ ] Mobile app builds without errors
- [ ] Postman/curl can POST to login endpoint
- [ ] Mobile can successfully authenticate
- [ ] Tokens stored securely on device
```

---

### **Week 1: Capture Session & QR (Days 6–12)**

**Goals**:
- QR-based handshake working end-to-end
- Web can trigger mobile capture session
- Mobile can claim session with one-time token

**Backend Tasks**:
1. ✅ CaptureSession model completed
2. ✅ Session creation endpoint: `POST /api/v1/capture-sessions`
3. ✅ Session claim endpoint: `POST /api/v1/capture-sessions/{id}/claim`
4. ✅ One-time token generation + hashing
5. ✅ QR payload generation (URL-encoded)
6. ✅ Audit logging for session events
7. ✅ Integration tests for session flow

**Mobile Tasks**:
1. ✅ QR scanner screen (using mobile_scanner package)
2. ✅ QR decoder (extract session_id + token from payload)
3. ✅ Claim session endpoint integration
4. ✅ Error handling (invalid QR, expired session, etc.)
5. ✅ UI: "Waiting for camera…" → "Scanning…" → "Session claimed ✓"

**Testing**:
1. Web admin panel: Click "Create test session" → shows QR
2. Mobile: Open app → "Scan for JV" → scan QR
3. Verify backend: Session status changes from `created` → `claimed`

**Deliverable**:
```
POST /api/v1/capture-sessions (web initiates)
  ↓
QR Code shown on web
  ↓
Mobile scans QR
  ↓
POST /api/v1/capture-sessions/{id}/claim (mobile claims)
  ↓
Backend responds with success; session status = "claimed"
```

**Checklist**:
```
- [ ] QR code generated and renders correctly
- [ ] Mobile can scan and extract data
- [ ] Claim endpoint validates token correctly
- [ ] Session state machine transitions properly
- [ ] Audit logs all actions
```

---

### **Week 2: Document Capture (Days 13–19)**

**Goals**:
- Mobile can capture multi-page documents
- Auto-crop, de-skew, quality detection working
- Preview before upload

**Mobile Tasks**:
1. ✅ Camera integration (camera package)
2. ✅ Auto-crop + de-skew (use ML Kit or image processing)
3. ✅ Multi-page capture flow:
   - Capture page 1 → preview → confirm/retake
   - "Add another page" button
   - Repeat for pages 2, 3, etc.
   - "Done" → summary screen
4. ✅ Glare detection warning
5. ✅ Blur detection warning (Phase 2)
6. ✅ Local storage of captured images (app sandbox)
7. ✅ Gallery view: thumbnail of each page

**UI Screens**:
- `CameraScreen`: Live viewfinder + capture button
- `PreviewScreen`: Single page preview + retake/confirm buttons
- `SummaryScreen`: All pages in grid + delete/reorder options

**Integration**:
- After claiming session, transition to `CameraScreen`
- User captures pages
- User confirms → ready for upload

**Checklist**:
```
- [ ] Camera opens correctly (permission handling)
- [ ] Auto-crop detects document edges
- [ ] De-skew corrects tilted photos
- [ ] Multi-page flow works smoothly
- [ ] Images stored in secure app sandbox (not gallery)
- [ ] Summary screen shows all pages
```

---

### **Week 3: Upload & Status Tracking (Days 20–26)**

**Goals**:
- Mobile uploads documents to backend
- Retry logic + progress tracking
- Real-time status updates on web

**Backend Tasks**:
1. ✅ CapturedDocument model + storage integration
2. ✅ Upload endpoint: `POST /api/v1/capture-sessions/{id}/upload`
3. ✅ Multipart file handling (10MB max per file, 50MB total)
4. ✅ Checksum validation (SHA-256)
5. ✅ Malware scan placeholder (ClamAV or cloud provider)
6. ✅ Rate limiting per user/device
7. ✅ File storage to S3/MinIO/local filesystem
8. ✅ Enqueue extraction job (Celery)

**Mobile Tasks**:
1. ✅ Multipart upload implementation (Dio)
2. ✅ SHA-256 checksum computation (on device)
3. ✅ Retry logic with exponential backoff (max 3 retries)
4. ✅ Upload progress bar (bytes / total)
5. ✅ Cancel upload in-flight
6. ✅ Network error handling (show retry UI)

**Real-Time Updates (Choose one for MVP)**:
- **Option A (Recommended)**: Polling
  - Mobile polls `GET /api/v1/capture-sessions/{id}` every 2 seconds
  - Show status: "Uploaded" → "Processing…" → "Done"
- **Option B (Phase 1)**: WebSocket
  - `/ws/capture-sessions/{id}`
  - Server pushes status updates

**Backend Workflow**:
1. Upload completes → status = `uploaded`
2. Enqueue Celery job: `extract_document.delay(document_id, session_id)`
3. Status = `extracting` (if polling, client sees this)
4. Worker processes OCR
5. Status = `extracted`
6. Client receives full extraction result

**Checklist**:
```
- [ ] Multipart upload works with retry
- [ ] Checksum validated server-side
- [ ] Progress bar shows upload progress
- [ ] Status updates reflect in real-time
- [ ] Network dropout handled gracefully
- [ ] Files encrypted at rest (S3 SSE)
```

---

### **Week 4: OCR & Extraction (Days 27–33)**

**Goals**:
- OCR (Tesseract or cloud) extracts fields from documents
- Confidence scoring per field
- Evidence (bbox + matched text) stored

**Backend Tasks**:
1. ✅ DocumentExtraction model
2. ✅ ExtractedField model + evidence storage
3. ✅ OCR service abstraction (pluggable provider):
   - **Local**: Tesseract (fast, on-device processing)
   - **Cloud**: Google Vision, Azure Form Recognizer
4. ✅ Celery task: `extract_document()`
5. ✅ Field extraction logic:
   - Supplier name / company
   - Invoice date
   - Invoice no
   - Total amount
   - Tax amount
6. ✅ Confidence scoring (based on OCR confidence + regex match)
7. ✅ Error handling (bad image, OCR timeout, etc.)

**Field Extraction Approach**:
```
1. Pre-process image:
   - De-noise, enhance contrast, deskew (if not done mobile-side)
   
2. Run OCR:
   - Tesseract: tesseract.image_to_data() → returns text + bbox
   - Vision API: annotateImage() → returns entities + confidence
   
3. Parse fields:
   - Supplier: Look for "Company Name", "Supplier", "Invoice from"
   - Date: Regex for DD/MM/YYYY, MM/DD/YYYY, YYYY-MM-DD
   - Invoice No: Pattern matching (INV-*, #123456, etc.)
   - Amount: Currency symbol + digits
   - Tax: "VAT", "GST", "Tax" keyword + amount
   
4. Confidence scoring:
   - If regex matches precisely: 0.95–1.0
   - If OCR confidence high (>0.85): 0.80–0.95
   - If fuzzy match or low OCR confidence: 0.60–0.80
   - If not found: 0.0 (skip field)
   
5. Evidence:
   - Store bbox (x1, y1, x2, y2) of matched region
   - Store matched_text from image
   - Store page number
```

**Testing**:
- Use 10–20 real invoices from customers
- Manually verify extracted fields
- Track accuracy (% correct extractions)
- Target: 85%+ accuracy for major fields (supplier, amount, date)

**Checklist**:
```
- [ ] OCR service runs asynchronously (Celery)
- [ ] Fields extracted with >80% confidence
- [ ] Evidence (bbox + text) stored correctly
- [ ] Error cases handled (no text, image too small, etc.)
- [ ] Test accuracy on real invoices
- [ ] Performance target: <10 sec per page (cloud), <30 sec (local)
```

---

### **Week 5: Journal Voucher Mapping (Days 34–40)**

**Goals**:
- Extract fields mapped to JV lines (debit/credit, GL, amount)
- Confidence + mapping reason stored
- Risk flags identified

**Backend Tasks**:
1. ✅ JournalDraftSuggestion model
2. ✅ Mapping rules engine (rules-first approach):
   - Vendor lookup → preferred GL + cost center
   - Keyword matching → GL suggestions
   - Document type → credit account (AP vs. Cash vs. Petty Cash)
   - Tax handling → VAT input/output
3. ✅ Mapping reason JSON (for audit + user trust)
4. ✅ Risk flags:
   - Low confidence fields (< 0.8)
   - Missing vendor in master data
   - Unusual amounts (outlier detection)
   - Multiple possible mappings
5. ✅ Preview URLs (signed S3/MinIO URLs, 1-hour TTL)

**Mapping Rules Example**:

```python
def map_to_jv_lines(extraction_result, company):
    fields = {f['field_key']: f for f in extraction_result['fields']}
    
    # Rule 1: Vendor lookup
    vendor = fields.get('supplier_name', {}).get('value')
    vendor_obj = Vendor.objects.filter(name__iexact=vendor, company=company).first()
    
    if vendor_obj:
        expense_gl = vendor_obj.preferred_gl_code
        confidence = 0.95
        mapping_reason = f"Vendor '{vendor}' has preferred GL {expense_gl}"
    else:
        # Rule 2: Keyword matching
        keywords = extract_keywords_from_invoice(extraction_result)
        expense_gl = match_keywords_to_gl(keywords, company)
        confidence = 0.70
        mapping_reason = f"Keyword match: {', '.join(keywords)}"
    
    # Rule 3: Tax handling
    tax = fields.get('tax_amount', {}).get('value')
    tax_gl = '2110' if tax else None  # VAT Input
    
    # Rule 4: Default balancing line (AP)
    ap_gl = find_ap_account(vendor or 'Unknown', company)
    
    # Construct JV lines
    lines = [
        {
            'debit_credit': 'DR',
            'gl_code': expense_gl,
            'amount': fields['subtotal']['value'],
            'confidence': confidence,
            'mapping_reason': mapping_reason,
        },
    ]
    
    if tax_gl:
        lines.append({
            'debit_credit': 'DR',
            'gl_code': tax_gl,
            'amount': tax,
            'confidence': 0.85,
            'mapping_reason': 'Tax detected on supplier invoice',
        })
    
    lines.append({
        'debit_credit': 'CR',
        'gl_code': ap_gl,
        'amount': fields['total_amount']['value'],
        'confidence': 0.95,
        'mapping_reason': f'Crediting supplier AP: {vendor or "Unknown"}',
    })
    
    return lines
```

**Risk Flags Example**:

```python
risk_flags = []

# Low confidence
for field in extraction['fields']:
    if field['confidence'] < 0.80:
        risk_flags.append({
            'flag': 'low_confidence_field',
            'field': field['field_key'],
            'confidence': field['confidence'],
            'message': f"{field['field_key']} confidence is {field['confidence']:.0%}. Please verify."
        })

# Missing vendor
if not vendor_obj:
    risk_flags.append({
        'flag': 'missing_vendor',
        'message': f"Vendor '{vendor}' not found in master data. Check name spelling."
    })

# Unusual amounts
if is_outlier(amount, historical_data):
    risk_flags.append({
        'flag': 'unusual_amount',
        'amount': amount,
        'message': f"Amount {amount} is unusual. Past 30 days average: {avg}."
    })
```

**Checklist**:
```
- [ ] Vendor matching works (exact + fuzzy)
- [ ] Keyword mapping matches invoices to GLs
- [ ] JV lines generated with correct debit/credit
- [ ] Confidence per line reflects accuracy
- [ ] Mapping reasons are clear + helpful
- [ ] Risk flags identify potential issues
- [ ] Signed preview URLs have correct TTL
```

---

### **Week 6: Web UI Integration (Days 41–47)**

**Goals**:
- Web JV form auto-fills from mobile scan
- Confidence badges + risk flags displayed
- User can review + adjust before saving

**Web Tasks** (React/Vue/Django template):
1. ✅ "Scan with phone" button on JV Create screen
2. ✅ Modal shows:
   - QR code + "Waiting for phone…"
   - Status steps (Captured → Uploaded → Extracted)
   - Cancel button
3. ✅ Real-time updates (polling or WebSocket)
4. ✅ Auto-fill logic:
   - Empty field → auto-populate
   - Existing field → show AI suggestion (one-click accept)
5. ✅ Confidence badges:
   - Green (>90%), Yellow (80–90%), Orange (60–80%), Red (<60%)
6. ✅ Risk flags displayed:
   - Modal with warnings + "Acknowledge" button
7. ✅ Evidence preview (click field → show image bbox + text)
8. ✅ Save as Draft JV (linking extraction to JV immutably)

**Form Patching Rules**:

```javascript
function autoFillJVForm(extractionResult, currentForm) {
  const patches = [];

  // Header fields
  if (!currentForm.vendor && extractionResult.fields.supplier_name) {
    patches.push({
      field: 'vendor',
      newValue: extractionResult.fields.supplier_name.value,
      confidence: extractionResult.fields.supplier_name.confidence,
      source: 'extraction',
    });
  }

  if (!currentForm.voucherDate && extractionResult.fields.invoice_date) {
    patches.push({
      field: 'voucherDate',
      newValue: extractionResult.fields.invoice_date.value,
      confidence: extractionResult.fields.invoice_date.confidence,
      source: 'extraction',
    });
  }

  // JV lines (clear + rebuild)
  const newLines = extractionResult.suggestedJVLines.map(line => ({
    debitCredit: line.debit_credit,
    glCode: line.gl_code,
    glName: line.gl_name,
    amount: line.amount,
    confidence: line.confidence,
    mappingReason: line.mapping_reason,
  }));

  patches.push({
    field: 'jvLines',
    newValue: newLines,
    source: 'extraction',
  });

  // Apply patches
  patches.forEach(patch => {
    if (patch.confidence >= 0.85) {
      // High confidence: auto-populate
      currentForm[patch.field] = patch.newValue;
    } else {
      // Medium confidence: show suggestion UI
      currentForm[patch.field + '_suggestion'] = {
        value: patch.newValue,
        confidence: patch.confidence,
        source: patch.source,
      };
    }
  });

  return currentForm;
}
```

**Checklist**:
```
- [ ] "Scan with phone" button visible on JV form
- [ ] QR modal shows + updates in real-time
- [ ] Form auto-fills correctly
- [ ] Confidence badges color-coded
- [ ] Risk flags modal shows + can be acknowledged
- [ ] Evidence preview (click field → bbox overlay)
- [ ] JV saved as Draft (not posted)
- [ ] Extraction linked immutably to JV
```

---

### **Week 7: Polish & Testing (Days 48–56)**

**Goals**:
- End-to-end flow works (mobile → backend → web)
- Security checks complete
- Performance optimized

**Backend Tasks**:
1. ✅ Rate limiting tested (verify limits enforced)
2. ✅ Malware scan integrated
3. ✅ Audit logging complete + tested
4. ✅ Error messages user-friendly
5. ✅ API documentation (OpenAPI/Swagger)
6. ✅ Integration tests (full flow + edge cases)
7. ✅ Performance: extraction <10 sec (cloud), <30 sec (local)

**Mobile Tasks**:
1. ✅ Error dialogs for all failure paths
2. ✅ Offline queue (if no network, queue locally + retry)
3. ✅ Loading states consistent
4. ✅ Logging (device logs for debugging)
5. ✅ App signing (for beta distribution)
6. ✅ Permissions: Camera, file access

**Web Tasks**:
1. ✅ Form validation (JV must balance before posting)
2. ✅ Extraction history (view past scans)
3. ✅ Error messages + retry UI
4. ✅ A/B testing: Which confidence threshold for auto-fill?

**Testing Protocol**:
```
1. Happy path: Scan bill → extract → auto-fill → save (target: <2 min)
2. Low confidence: Bill with poor image → extract + risk flags → user corrects
3. Network failure: Scan → upload fails → retry on reconnect
4. Concurrent users: 20 users scanning simultaneously → no cross-contamination
5. Security: Try to access other user's session → 403 Forbidden
6. Mobile offline: Capture without internet → queue locally → upload later
```

**Performance Targets**:
- Capture to upload: <30 sec
- Upload to extraction: <30 sec (cloud), <60 sec (local)
- Extraction to web display: <5 sec (polling or WebSocket)
- **Total: Scan → auto-fill on web < 2 minutes**

**Checklist**:
```
- [ ] Full flow tested end-to-end (10+ times)
- [ ] All error paths have user-friendly messages
- [ ] Security checklist passed (see Section 9 of spec)
- [ ] Performance targets met
- [ ] Offline queue working
- [ ] Mobile app signed for beta
- [ ] API documentation complete
- [ ] Test coverage >80%
```

---

### **Week 8: Beta Launch (Days 57–60)**

**Goals**:
- Release to internal beta testers
- Collect feedback
- Fix critical bugs

**Tasks**:
1. ✅ Deploy to staging environment
2. ✅ Distribute mobile app to beta testers:
   - iOS: TestFlight
   - Android: Play Console Internal Testing
3. ✅ Setup beta feedback form (in-app or Google Form)
4. ✅ Daily monitoring of errors + performance
5. ✅ Fix P0 (critical) + P1 (high) bugs

**Beta Criteria**:
- 10–20 internal finance users
- 2-week beta period
- Target: >90% uptime, <5 critical bugs

**Success = Ready for Production Launch**

---

## PART 3: PHASE 1 ROADMAP (Weeks 9–24)

### Phase 1A: Push Notifications (Weeks 9–10)

**Why**: Instead of QR scanning, web shows list of user's devices and sends push notification.

**Implementation**:
- Device registration: Store FCM (Android) / APNs (iOS) tokens
- Web: "Send to Safat's iPhone" → FCM push
- Mobile: Tap notification → claim session → open camera

---

### Phase 1B: Offline Queue & Batch Sync (Weeks 11–12)

**Why**: Support field users without stable internet.

**Implementation**:
- Queue captures locally (SQLite)
- Background sync when WiFi available
- Batch upload (5 documents in one request)

---

### Phase 1C: Vendor Template Learning (Weeks 13–14)

**Why**: Over time, learn from user corrections to improve extraction.

**Implementation**:
- Track corrections: User changes extracted field → log it
- Build vendor-specific extraction models
- Re-train OCR models weekly

---

### Phase 1D: Expense Reporting (Weeks 15–18)

**Why**: Users bundle multiple receipts into an expense report.

**Implementation**:
- New screen: "Create Expense Report"
- Scan multiple receipts, attach to report
- Draft report → submit to approver
- Web: Approver reviews + approves

---

### Phase 1E: Approvals on Mobile (Weeks 19–22)

**Why**: Finance users can approve JVs from phone.

**Implementation**:
- Notification: "JV #123 awaiting approval"
- Mobile: View JV details + attached scan
- Approve/reject/request changes
- Logged + audit-trailed

---

### Phase 1F: Auto-Posting for Low-Risk (Weeks 23–24)

**Why**: For small, recurring expenses, skip approval.

**Implementation**:
- Rules engine: "If amount < BDT 5,000 AND vendor is known → auto-post"
- Still audit-trailed, still reversible
- Requires finance team approval to enable

---

## PART 4: DEPLOYMENT INFRASTRUCTURE

### Option 1: AWS (Recommended for production)

```
┌─────────────────────────────────────────┐
│  CloudFront (CDN)                       │
│  - Serves mobile app builds             │
│  - Caches API responses                 │
└──────────────┬──────────────────────────┘
               ↓
        ┌──────────────────┐
        │ ALB (Load Balancer)
        └──────────┬───────┘
                   ↓
        ┌──────────────────────────────────┐
        │ ECS (Django + DRF)               │
        │ - Auto-scaling (2–10 tasks)      │
        │ - Fargate (serverless)           │
        └──────────────┬───────────────────┘
                       ↓
        ┌──────────────────────────────────┐
        │ RDS (PostgreSQL)                 │
        │ - Multi-AZ for HA                │
        │ - Automated backups              │
        └──────────────────────────────────┘
                       
        ┌──────────────────────────────────┐
        │ ElastiCache (Redis)              │
        │ - For Celery queue               │
        │ - Session cache                  │
        └──────────────────────────────────┘

        ┌──────────────────────────────────┐
        │ S3 (Document Storage)            │
        │ - Encryption at rest (SSE)       │
        │ - CloudFront distribution        │
        │ - Lifecycle policy (7-year retention)
        └──────────────────────────────────┘

        ┌──────────────────────────────────┐
        │ SQS + Lambda (Celery alternative)│
        │ - For OCR extraction jobs        │
        │ - Auto-scaling based on queue    │
        └──────────────────────────────────┘
```

**Terraform example** (IaC):

```hcl
# terraform/main.tf
provider "aws" {
  region = "us-east-1"
}

# RDS
resource "aws_db_instance" "postgres" {
  identifier             = "twist-erp-db"
  engine                 = "postgres"
  engine_version         = "15.3"
  instance_class         = "db.t4g.medium"
  allocated_storage      = 100
  storage_encrypted      = true
  
  db_name  = "twist_erp"
  username = "twist"
  password = random_password.db_password.result

  multi_az = true
  backup_retention_period = 30
}

# ElastiCache Redis
resource "aws_elasticache_cluster" "redis" {
  cluster_id           = "twist-redis"
  engine               = "redis"
  engine_version       = "7.0"
  node_type            = "cache.t4g.micro"
  num_cache_nodes      = 1
  port                 = 6379
  parameter_group_name = "default.redis7"
}

# S3
resource "aws_s3_bucket" "documents" {
  bucket = "twist-erp-documents"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "documents" {
  bucket = aws_s3_bucket.documents.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# ECS
resource "aws_ecs_cluster" "main" {
  name = "twist-erp-cluster"
}

resource "aws_ecs_service" "django" {
  name            = "twist-django"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.django.arn
  desired_count   = 2
  launch_type     = "FARGATE"
  
  load_balancer {
    target_group_arn = aws_lb_target_group.django.arn
    container_name   = "django"
    container_port   = 8000
  }
}

# Output
output "api_url" {
  value = aws_lb.main.dns_name
}
```

### Option 2: Self-hosted (DigitalOcean / Linode)

```yaml
# docker-compose.prod.yml
version: '3.8'

services:
  postgres:
    image: postgres:15
    volumes:
      - postgres_data:/var/lib/postgresql/data
    environment:
      POSTGRES_DB: twist_erp
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    restart: always

  redis:
    image: redis:7
    volumes:
      - redis_data:/data
    restart: always

  django:
    image: twist-erp:latest
    ports:
      - "8000:8000"
    environment:
      DATABASE_URL: postgresql://twist:${DB_PASSWORD}@postgres:5432/twist_erp
      REDIS_URL: redis://redis:6379
    depends_on:
      - postgres
      - redis
    restart: always

  celery:
    image: twist-erp:latest
    command: celery -A twist_erp worker -l info
    environment:
      DATABASE_URL: postgresql://twist:${DB_PASSWORD}@postgres:5432/twist_erp
      REDIS_URL: redis://redis:6379
    depends_on:
      - redis
    restart: always

  nginx:
    image: nginx:latest
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
      - ./ssl:/etc/nginx/ssl
    depends_on:
      - django
    restart: always

volumes:
  postgres_data:
  redis_data:
```

---

## PART 5: MONITORING & OBSERVABILITY

### Key Metrics

| Metric | Tool | Target |
|--------|------|--------|
| API Response Time | Datadog / New Relic | <200ms p95 |
| Extraction Latency | CloudWatch / Prometheus | <30s p95 |
| Error Rate (5xx) | Sentry / Rollbar | <0.1% |
| Session Success Rate | Custom dashboard | >99% |
| Upload Success Rate | S3 metrics | >99.5% |

### Setup (Sentry + Prometheus)

```python
# settings.py
import sentry_sdk
from sentry_sdk.integrations.django import DjangoIntegration

sentry_sdk.init(
    dsn="https://your-sentry-dsn@sentry.io/project",
    integrations=[DjangoIntegration()],
    traces_sample_rate=0.1,
)
```

```python
# prometheus metrics
from prometheus_client import Counter, Histogram

extraction_latency = Histogram('extraction_latency_seconds', 'Extraction time')
upload_success = Counter('upload_success_total', 'Successful uploads')
upload_failure = Counter('upload_failure_total', 'Failed uploads')
```

---

## PART 6: LAUNCH CHECKLIST

### Pre-Launch (2 weeks before)

- [ ] Security audit complete (pen test)
- [ ] Load testing: 200 concurrent users
- [ ] Data backup strategy in place
- [ ] Incident response plan documented
- [ ] Support team trained
- [ ] Mobile app available on App Store / Play Store

### Launch Day

- [ ] All systems green (dashboards monitored)
- [ ] Announce to users (email + in-app)
- [ ] Support team on standby (Slack channel)
- [ ] Capture feature flag (can roll back if needed)

### Post-Launch (2 weeks after)

- [ ] Monitor error rates + latency
- [ ] Collect user feedback
- [ ] Bug fixes prioritized by impact
- [ ] Performance optimization if needed

---

## PART 7: COST ESTIMATION

### Backend + Infrastructure (Monthly)

| Component | Cost | Notes |
|-----------|------|-------|
| RDS PostgreSQL (db.t4g.medium) | $60 | HA + backups |
| ElastiCache Redis | $20 | Small instance |
| ECS Fargate | $80 | 2 tasks, always-on |
| S3 | $50 | 1TB documents |
| OCR (Google Vision) | $100/10k calls | ~$1.50 per document |
| **Total** | **~$310/month** | Scales with usage |

### Mobile Development

| Item | Cost |
|------|------|
| Developer time (1 FTE) | Salary |
| Apple Developer Program | $99/year |
| Google Play Developer | $25 one-time |
| Testing devices (2 phones) | $400 |
| **Total Year 1** | **Salary + $524** |

---

## QUICK START COMMANDS

```bash
# Backend
cd twist_erp_backend
source venv/bin/activate
python manage.py runserver
celery -A twist_erp worker -l info

# Mobile
cd twist_mobile
flutter pub get
flutter run

# Docker (local dev)
docker-compose up -d
docker-compose logs -f django

# Deploy (AWS)
terraform apply -var-file=prod.tfvars
aws ecr push-image twist-erp:latest
aws ecs update-service --cluster twist-erp --service twist-django --force-new-deployment
```

---

**Good luck! You have a complete, production-ready blueprint. Start Week 0 today.**
