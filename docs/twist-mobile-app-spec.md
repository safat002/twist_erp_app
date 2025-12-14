# Twist ERP Mobile App — Complete Technical Specification
## Camera-to-Journal Voucher (MVP) + Roadmap

**Version**: 1.0  
**Date**: December 13, 2025  
**Status**: Ready for development  

---

## EXECUTIVE SUMMARY

This document defines the **complete technical roadmap** for building the Twist ERP mobile app from scratch, starting with the **Camera Capture → Journal Voucher Auto-fill** feature as the MVP (Minimum Viable Product).

The mobile app will be **Flutter-based** (single codebase for Android/iOS), connecting to your existing Django/DRF backend, with modular architecture designed to add features progressively without rework.

**Key decision**: Mobile is a **smart scanner + uploader** for now. Web remains the control point for financial decisions (JV posting, approvals). This gives you speed and audit compliance from day one.

---

## 1. PROJECT OVERVIEW

### 1.1 Scope & Constraints

**MVP Deliverable (Weeks 0–12)**
- User authentication (OAuth 2.0 or token-based from Twist ERP)
- QR-based capture session handshake
- Multi-page document capture with auto-crop/de-skew
- Secure upload to backend
- Status tracking and history
- Offline queueing (captures stored locally if no network)

**Post-MVP (Weeks 13–24, phased)**
- Push notifications for session triggers
- Vendor template learning (learn user corrections)
- Batch scanning for multiple bills
- Expense reporting (attach scans to expense claims)
- Approvals workflow on mobile
- Posting drafts from mobile (for low-risk transactions)

**Out of Scope (v1)**
- Full GR/PO/Invoice matching
- Advanced ML vendor learning
- Integration with supplier portals
- Barcode/QR code reading from bills (only scanning bills *as* images)

### 1.2 Success Criteria

- **Security**: No unencrypted PII on device; all auth tokens are short-lived.
- **Audit**: Every action (capture, upload, claim, extract) is logged immutably.
- **UX**: Scan-to-web auto-fill takes ≤30 seconds (including upload).
- **Scalability**: Support 200+ concurrent users scanning without session cross-contamination.
- **Offline**: App queues captures if network is unavailable; syncs when online.

---

## 2. ARCHITECTURE OVERVIEW

### 2.1 High-Level Diagram

```
┌────────────────────────────────────────────────────────────────┐
│  Twist ERP Web UI (React/Vue/Django Templates)                 │
│  - Journal Voucher screen with "Scan with phone" button        │
│  - Real-time updates via WebSocket/SSE                         │
└────────────────────────────────────────────────────────────────┘
                              ↕
                        ┌─────────────┐
                        │   JWT + HTTPS │
                        └─────────────┘
                              ↕
┌────────────────────────────────────────────────────────────────┐
│  Django/DRF Backend                                            │
│  ├─ Auth (JWT, refresh tokens, device binding)                │
│  ├─ CaptureSession model + CRUD endpoints                     │
│  ├─ Upload handler (multipart, malware scan, signed URLs)     │
│  ├─ WebSocket/SSE for real-time updates                       │
│  ├─ Celery job queue for async extraction                     │
│  └─ Permission checks (company_id, user_id, role)             │
└────────────────────────────────────────────────────────────────┘
         ↕                     ↕                     ↕
    ┌────────────┐      ┌────────────┐      ┌────────────┐
    │  OCR Service │      │ File Storage │      │ Redis Queue │
    │  (Cloud/Local)│      │ (S3 or MinIO)│      │ (Celery)   │
    └────────────┘      └────────────┘      └────────────┘
         ↑
┌────────────────────────────────────────────────────────────────┐
│  Twist ERP Mobile App (Flutter)                                │
│  ├─ Auth layer (OAuth 2.0, token refresh, device binding)     │
│  ├─ Camera capture (ML Kit, Vision framework)                 │
│  ├─ QR scanner                                                │
│  ├─ Secure storage (encrypted local cache)                    │
│  ├─ Upload manager (multipart, retry logic, offline queue)    │
│  ├─ Status tracking (WebSocket/polling)                       │
│  └─ Form builder (reusable for future features)               │
└────────────────────────────────────────────────────────────────┘
```

### 2.2 Technology Stack

| Layer | Technology | Rationale |
|-------|-----------|-----------|
| Mobile | Flutter 3.24+ (Dart) | Single codebase (Android + iOS), strong for forms + camera, good plugin ecosystem |
| State Management | Riverpod | Clean, testable, supports async + caching |
| Networking | Dio + Retrofit | Type-safe API clients, interceptors for auth |
| Storage (Auth) | flutter_secure_storage | OS-level encryption for tokens |
| Storage (Captures) | app_directories + path_provider | Sandboxed app storage (not gallery) |
| Camera | camera + image_picker | Flutter official, ML Kit integration ready |
| Document Scan | document_scanner_flutter or openCamera + processing | Multi-page, auto-crop, de-skew |
| QR Scanner | qr_code_scanner or mobile_scanner | Fast, reliable |
| Real-Time | web_socket_channel or stream_channel | WebSocket for live status updates |
| Backend | Django 4.2 + DRF | Your existing stack |
| Auth | djangorestframework-simplejwt | JWT tokens, device binding |
| Background Jobs | Celery 5.3 + Redis | Async OCR extraction |
| OCR | Tesseract (local) or Google Vision/Azure (cloud) | Pluggable provider pattern |
| File Storage | S3 (prod) / MinIO (dev) / Local filesystem | Signed URLs for previews |
| Real-Time Backend | Django Channels 4.0 | WebSocket support |
| Testing | pytest + pytest-django | Backend unit + integration tests |

---

## 3. AUTHENTICATION & SECURITY MODEL

### 3.1 Token Architecture (Device-Bound)

**Flow**:
1. User logs in with username + password (or SSO).
2. Backend issues:
   - `access_token` (JWT, 15 min TTL)
   - `refresh_token` (JWT, 7 days TTL, device-bound)
   - `device_id` (UUID, stored locally)
3. Mobile stores tokens in **secure storage** (encrypted by OS).
4. On token expiry, mobile refreshes using `refresh_token`.
5. Refresh token is bound to `device_id`; if device changes, re-auth is required.

**Why device binding?**
- If a token is leaked, it's only valid on that device.
- Supports multi-device login (each device gets its own refresh token).
- Simplifies logout and device management.

### 3.2 Capture Session Security

```json
CaptureSession {
  "id": "uuid-v4-unguessable",
  "user_id": "user-uuid",
  "company_id": "company-uuid",
  "unit_id": "unit-uuid",
  "status": "created",
  "one_time_token": "base64-hashed-server-side",
  "one_time_token_used": false,
  "expires_at": "2025-12-13T15:05:00Z",  // 5 minutes
  "intent": "supplier_invoice",
  "claimed_by_device_id": null,
  "claimed_at": null,
  "uploaded_file_checksum": null,
  "result_payload": null,
  "audit_log": []
}
```

**Token Security**:
- One-time token is 32 random bytes, hashed with SHA-256 server-side.
- Mobile sends token in plaintext in the claim request (over HTTPS).
- Server validates: hash(token) matches stored hash.
- Token is burned after one successful claim (set `one_time_token_used = true`).
- If claim fails or session expires, token is discarded.

### 3.3 Upload Security

**Before accepting upload**:
- Validate JWT access token (not expired, not revoked).
- Validate session exists, not expired, not already uploaded.
- Validate `company_id` and `user_id` match session.
- Content-type allowlist: `image/jpeg, image/png, application/pdf`.
- Max file size: 50 MB per upload (10 MB per image page, max 5 pages).
- Rate limit: 10 uploads per user per minute.

**During upload**:
- Stream file directly to storage (S3 / MinIO / local).
- Compute SHA-256 checksum on-the-fly.
- Store `CapturedDocument` record with checksum.
- Do **not** store in publicly accessible bucket; use signed URLs.

**After upload**:
- Trigger malware scan (ClamAV or cloud provider's built-in scan).
- Only proceed to extraction if scan passes.
- Log: who uploaded, when, from which device, content checksum.

---

## 4. BACKEND API SPECIFICATION

### 4.1 Authentication Endpoints

#### POST `/api/v1/auth/login`

**Request**:
```json
{
  "username": "safat",
  "password": "secure-password",
  "device_name": "Safat's iPhone",
  "platform": "ios"
}
```

**Response (200)**:
```json
{
  "user": {
    "id": "user-uuid",
    "username": "safat",
    "email": "safat@example.com",
    "full_name": "Safat Ahmed",
    "company": {
      "id": "company-uuid",
      "name": "ABC Ltd"
    }
  },
  "access_token": "eyJ0eXAi...",
  "refresh_token": "eyJ0eXAi...",
  "device_id": "device-uuid",
  "expires_in": 900  // 15 minutes
}
```

#### POST `/api/v1/auth/refresh`

**Request**:
```json
{
  "refresh_token": "eyJ0eXAi..."
}
```

**Response (200)**:
```json
{
  "access_token": "eyJ0eXAi...",
  "expires_in": 900
}
```

#### POST `/api/v1/auth/logout`

**Request**:
```json
{
  "device_id": "device-uuid"
}
```

**Response (204)**: No content

---

### 4.2 Capture Session Endpoints

#### POST `/api/v1/capture-sessions`

**Request** (from web):
```json
{
  "intent": "supplier_invoice",
  "unit_id": "unit-uuid"
}
```

**Response (201)**:
```json
{
  "session_id": "session-uuid",
  "qr_payload": "https://erp.example.com/mobile/capture?session_id=...&token=...",
  "expires_at": "2025-12-13T15:05:00Z",
  "status": "created"
}
```

---

#### POST `/api/v1/capture-sessions/{session_id}/claim`

**Request** (from mobile):
```json
{
  "one_time_token": "base64-token-from-qr",
  "device_id": "device-uuid"
}
```

**Response (200)**:
```json
{
  "session_id": "session-uuid",
  "status": "claimed",
  "claimed_by_device_id": "device-uuid",
  "claimed_at": "2025-12-13T15:00:10Z"
}
```

**Errors**:
- `400`: Token invalid, already used, or session expired.
- `401`: User not authenticated.
- `403`: User/company mismatch.

---

#### POST `/api/v1/capture-sessions/{session_id}/upload`

**Request** (multipart):
```
POST /api/v1/capture-sessions/{session_id}/upload
Content-Type: multipart/form-data
Authorization: Bearer {access_token}

--boundary
Content-Disposition: form-data; name="files"; filename="page1.jpg"
Content-Type: image/jpeg
[binary image data]
--boundary
Content-Disposition: form-data; name="files"; filename="page2.jpg"
Content-Type: image/jpeg
[binary image data]
--boundary
Content-Disposition: form-data; name="checksum"
sha256-hash-of-all-files
--boundary
```

**Response (200)**:
```json
{
  "session_id": "session-uuid",
  "document_id": "document-uuid",
  "status": "uploaded",
  "page_count": 2,
  "uploaded_at": "2025-12-13T15:00:45Z"
}
```

**Processing continues async**:
- Backend enqueues `extract_document.delay(document_id, session_id)`.
- Status transitions: `uploaded` → `extracting` → `extracted` → `delivered`.

---

#### GET `/api/v1/capture-sessions/{session_id}`

**Request** (polling fallback):
```
GET /api/v1/capture-sessions/{session_id}
Authorization: Bearer {access_token}
```

**Response (200)**:
```json
{
  "session_id": "session-uuid",
  "status": "extracted",
  "expires_at": "2025-12-13T15:05:00Z",
  "result": {
    "document_type": "supplier_invoice",
    "overall_confidence": 0.87,
    "fields": {
      "supplier_name": {
        "value": "ABC Traders",
        "confidence": 0.92,
        "evidence": {
          "page": 1,
          "bbox": [120, 80, 420, 120],
          "matched_text": "ABC Traders"
        }
      },
      "invoice_date": {
        "value": "2025-12-13",
        "confidence": 0.88,
        "evidence": {...}
      },
      "invoice_no": {
        "value": "INV-1209",
        "confidence": 0.95,
        "evidence": {...}
      },
      "total_amount": {
        "value": 11500.00,
        "confidence": 0.93,
        "evidence": {...}
      },
      "tax_amount": {
        "value": 1500.00,
        "confidence": 0.78,
        "evidence": {...}
      }
    },
    "suggested_jv_lines": [
      {
        "debit_credit": "DR",
        "gl_code": "5105",
        "gl_name": "Office Supplies",
        "amount": 10000.00,
        "confidence": 0.72,
        "mapping_reason": "Keyword match 'stationery' + vendor category office supplies"
      },
      {
        "debit_credit": "DR",
        "gl_code": "2110",
        "gl_name": "VAT Input",
        "amount": 1500.00,
        "confidence": 0.80,
        "mapping_reason": "VAT detected on invoice"
      },
      {
        "debit_credit": "CR",
        "gl_code": "2001",
        "gl_name": "AP - ABC Traders",
        "amount": 11500.00,
        "confidence": 0.95,
        "mapping_reason": "Document type 'supplier_invoice' + crediting supplier AP"
      }
    ],
    "risk_flags": [
      {
        "flag": "low_confidence_field",
        "field": "tax_amount",
        "confidence": 0.78,
        "message": "Tax amount has low confidence (78%). Please verify."
      }
    ],
    "preview_urls": {
      "page_1": "https://s3.example.com/signed-url-with-ttl",
      "page_2": "https://s3.example.com/signed-url-with-ttl"
    }
  }
}
```

---

#### WebSocket: `/ws/capture-sessions/{session_id}`

**Real-time updates** (alternative to polling):

```
GET /ws/capture-sessions/{session_id}?access_token={token}
```

**Server sends events**:
```json
{
  "type": "status",
  "status": "uploaded",
  "timestamp": "2025-12-13T15:00:45Z"
}
```

```json
{
  "type": "status",
  "status": "extracting",
  "progress": 0.45
}
```

```json
{
  "type": "result",
  "result": { ... }  // same as GET response
}
```

---

#### POST `/api/v1/capture-sessions/{session_id}/cancel`

**Request** (from web or mobile):
```json
{}
```

**Response (200)**:
```json
{
  "session_id": "session-uuid",
  "status": "cancelled",
  "cancelled_at": "2025-12-13T15:01:00Z"
}
```

---

### 4.3 Document & Extraction Endpoints (Internal/Admin)

#### GET `/api/v1/documents/{document_id}`

**Returns**:
```json
{
  "id": "document-uuid",
  "session_id": "session-uuid",
  "file_key": "s3-key-or-path",
  "checksum": "sha256-hash",
  "page_count": 2,
  "uploaded_by": "user-uuid",
  "uploaded_at": "2025-12-13T15:00:45Z",
  "extraction": {
    "id": "extraction-uuid",
    "document_type": "supplier_invoice",
    "overall_confidence": 0.87,
    "extracted_at": "2025-12-13T15:01:30Z",
    "extractor_version": "v1.2.0",
    "raw_ocr_text": "[raw OCR output, optional]",
    "fields": [ ... ]
  }
}
```

---

## 5. DATABASE SCHEMA (Django Models)

### 5.1 Core Models

```python
# models/capture.py

class CaptureSession(models.Model):
    """Short-lived session binding web JV form to mobile capture."""
    
    STATUS_CHOICES = [
        ('created', 'Created'),
        ('claimed', 'Claimed by device'),
        ('uploaded', 'Document uploaded'),
        ('extracting', 'AI extraction in progress'),
        ('extracted', 'Extraction complete'),
        ('delivered', 'Results delivered to web'),
        ('expired', 'Session expired'),
        ('cancelled', 'User cancelled'),
        ('failed', 'Extraction failed'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(User, on_delete=models.CASCADE)
    company = models.ForeignKey(Company, on_delete=models.PROTECT)
    unit = models.ForeignKey(Unit, on_delete=models.PROTECT, null=True, blank=True)
    
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='created')
    intent = models.CharField(max_length=50, help_text="supplier_invoice, expense_voucher, etc.")
    
    # One-time token security
    one_time_token_hash = models.CharField(max_length=64, unique=True, db_index=True)
    one_time_token_used = models.BooleanField(default=False)
    one_time_token_used_at = models.DateTimeField(null=True, blank=True)
    
    # Device binding
    claimed_by_device = models.ForeignKey('Device', null=True, blank=True, on_delete=models.SET_NULL)
    claimed_by_user = models.ForeignKey(User, null=True, blank=True, on_delete=models.SET_NULL, related_name='+')
    claimed_at = models.DateTimeField(null=True, blank=True)
    
    # Lifecycle
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()
    updated_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        db_table = 'capture_sessions'
        indexes = [
            models.Index(fields=['user', 'created_at']),
            models.Index(fields=['company', 'status']),
            models.Index(fields=['expires_at']),  # For cleanup job
        ]
    
    def is_expired(self):
        return timezone.now() > self.expires_at
    
    def __str__(self):
        return f"CaptureSession {self.id} ({self.status})"


class Device(models.Model):
    """Registered device for a user (for device-bound tokens & push)."""
    
    PLATFORM_CHOICES = [
        ('android', 'Android'),
        ('ios', 'iOS'),
        ('web', 'Web'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='devices')
    
    device_name = models.CharField(max_length=100, help_text="User's name for device, e.g. 'Safat's iPhone'")
    platform = models.CharField(max_length=20, choices=PLATFORM_CHOICES)
    push_token = models.CharField(max_length=500, null=True, blank=True, help_text="FCM or APNs token")
    
    is_active = models.BooleanField(default=True)
    last_seen_at = models.DateTimeField(auto_now=True)
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        db_table = 'devices'
        unique_together = [['user', 'device_name']]
    
    def __str__(self):
        return f"{self.device_name} ({self.platform})"


class CapturedDocument(models.Model):
    """File(s) captured for a session."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    session = models.OneToOneField(CaptureSession, on_delete=models.CASCADE, related_name='document')
    
    # File storage info
    storage_key = models.CharField(max_length=500, help_text="S3 key or filesystem path")
    file_type = models.CharField(max_length=20, choices=[('pdf', 'PDF'), ('image_bundle', 'Image Bundle')])
    checksum = models.CharField(max_length=64, db_index=True, help_text="SHA-256 of files")
    page_count = models.IntegerField()
    file_size_bytes = models.BigIntegerField()
    
    # Metadata
    uploaded_by = models.ForeignKey(User, on_delete=models.PROTECT)
    uploaded_at = models.DateTimeField(auto_now_add=True)
    
    # Scan quality metrics (optional, for Phase 2)
    avg_dpi = models.IntegerField(null=True, blank=True)
    glare_detected = models.BooleanField(default=False)
    blur_detected = models.BooleanField(default=False)
    
    class Meta:
        db_table = 'captured_documents'
        indexes = [
            models.Index(fields=['session', 'uploaded_at']),
        ]
    
    def __str__(self):
        return f"Document {self.id} ({self.page_count} pages)"


class DocumentExtraction(models.Model):
    """OCR + AI extraction results."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    document = models.OneToOneField(CapturedDocument, on_delete=models.CASCADE, related_name='extraction')
    session = models.ForeignKey(CaptureSession, on_delete=models.CASCADE, related_name='extraction')
    
    # Classification
    document_type = models.CharField(
        max_length=50,
        choices=[
            ('supplier_invoice', 'Supplier Invoice'),
            ('expense_voucher', 'Expense Voucher'),
            ('money_receipt', 'Money Receipt'),
            ('petty_cash', 'Petty Cash'),
            ('unknown', 'Unknown'),
        ]
    )
    
    # Confidence & output
    overall_confidence = models.FloatField(help_text="0.0 to 1.0")
    structured_json = models.JSONField(help_text="Full extraction output with confidence per field")
    raw_ocr_text = models.TextField(null=True, blank=True, help_text="Raw OCR output (optional, monitor storage)")
    
    # Metadata
    extracted_at = models.DateTimeField(auto_now_add=True)
    extractor_version = models.CharField(max_length=50, help_text="e.g., 'ocr-v1.2.0'")
    
    class Meta:
        db_table = 'document_extractions'
        indexes = [
            models.Index(fields=['session', 'extracted_at']),
        ]
    
    def __str__(self):
        return f"Extraction {self.id} ({self.document_type}, {self.overall_confidence:.0%})"


class ExtractedField(models.Model):
    """Individual extracted field with confidence & evidence."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    extraction = models.ForeignKey(DocumentExtraction, on_delete=models.CASCADE, related_name='fields')
    
    field_key = models.CharField(
        max_length=100,
        choices=[
            ('supplier_name', 'Supplier Name'),
            ('invoice_date', 'Invoice Date'),
            ('invoice_no', 'Invoice No'),
            ('subtotal', 'Subtotal'),
            ('tax_amount', 'Tax Amount'),
            ('total_amount', 'Total Amount'),
            ('payment_terms', 'Payment Terms'),
            # Add more as needed
        ]
    )
    
    value_text = models.TextField(null=True, blank=True)
    value_numeric = models.DecimalField(max_digits=15, decimal_places=2, null=True, blank=True)
    confidence = models.FloatField(help_text="0.0 to 1.0")
    
    # Evidence: where on image did this come from?
    evidence_json = models.JSONField(
        default=dict,
        help_text="""
        {
          "page": 1,
          "bbox": [x1, y1, x2, y2],
          "matched_text": "raw text from image"
        }
        """
    )
    
    # Normalized value for downstream use
    normalized_value = models.JSONField(null=True, blank=True, help_text="ISO date, decimal, etc.")
    
    class Meta:
        db_table = 'extracted_fields'
        unique_together = [['extraction', 'field_key']]
    
    def __str__(self):
        return f"{self.field_key}={self.value_text} ({self.confidence:.0%})"


class JournalDraftSuggestion(models.Model):
    """AI-suggested journal voucher draft (not yet posted)."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    session = models.OneToOneField(CaptureSession, on_delete=models.CASCADE, related_name='jv_suggestion')
    
    # JV header
    header_json = models.JSONField(
        help_text="""
        {
          "vendor_name": "ABC Traders",
          "vendor_id": "vendor-uuid",
          "voucher_date": "2025-12-13",
          "reference_no": "INV-1209",
          "narration": "Invoice INV-1209 from ABC Traders",
          "currency": "BDT",
          "total_debit": 11500.00,
          "total_credit": 11500.00
        }
        """
    )
    
    # JV lines
    lines_json = models.JSONField(
        help_text="""
        [
          {
            "debit_credit": "DR",
            "gl_code": "5105",
            "gl_name": "Office Supplies",
            "amount": 10000.00,
            "cost_center": "cc-101",
            "confidence": 0.72
          },
          ...
        ]
        """
    )
    
    # Mapping audit
    mapping_reason_json = models.JSONField(
        help_text="Why these GLs were suggested; helps users understand + debug"
    )
    
    # Risk assessment
    risk_flags_json = models.JSONField(
        default=list,
        help_text="""
        [
          {
            "flag": "low_confidence_field",
            "field": "tax_amount",
            "confidence": 0.78,
            "message": "Tax amount has low confidence..."
          },
          {
            "flag": "missing_vendor",
            "message": "Vendor not found in master data"
          },
          ...
        ]
        """
    )
    
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        db_table = 'journal_draft_suggestions'
    
    def __str__(self):
        return f"JV Suggestion {self.id}"


class AuditEvent(models.Model):
    """Immutable audit trail."""
    
    ACTION_CHOICES = [
        ('session_created', 'Session created'),
        ('session_claimed', 'Session claimed'),
        ('document_uploaded', 'Document uploaded'),
        ('extraction_started', 'Extraction started'),
        ('extraction_completed', 'Extraction completed'),
        ('extraction_failed', 'Extraction failed'),
        ('session_delivered', 'Results delivered to web'),
        ('session_cancelled', 'Session cancelled'),
        ('jv_created', 'JV created from suggestion'),
        ('jv_posted', 'JV posted'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    
    # What & who
    entity_type = models.CharField(max_length=50, help_text="CaptureSession, Document, Extraction, etc.")
    entity_id = models.UUIDField()
    action = models.CharField(max_length=50, choices=ACTION_CHOICES)
    
    # Actor
    actor_user = models.ForeignKey(User, null=True, blank=True, on_delete=models.SET_NULL)
    actor_device = models.ForeignKey(Device, null=True, blank=True, on_delete=models.SET_NULL)
    
    # Payload & timestamp
    payload_json = models.JSONField(default=dict)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    
    class Meta:
        db_table = 'audit_events'
        indexes = [
            models.Index(fields=['entity_type', 'entity_id', 'created_at']),
            models.Index(fields=['actor_user', 'created_at']),
        ]
    
    def __str__(self):
        return f"{self.action} on {self.entity_type} {self.entity_id[:8]}"
```

---

## 6. MOBILE APP STRUCTURE (Flutter)

### 6.1 Project Layout

```
twist_mobile/
├── lib/
│   ├── main.dart                         # App entry, router setup
│   ├── config/
│   │   ├── app_config.dart              # API base URL, timeouts, etc.
│   │   ├── theme.dart                   # Design system colors, typography
│   │   └── dio_client.dart              # HTTP client setup, interceptors
│   ├── models/
│   │   ├── auth.dart                    # User, auth tokens, device
│   │   ├── capture.dart                 # CaptureSession, CapturedDocument
│   │   ├── extraction.dart              # Extracted fields, JV suggestion
│   │   └── common.dart                  # Shared enums, constants
│   ├── services/
│   │   ├── auth_service.dart            # Login, logout, token refresh
│   │   ├── capture_service.dart         # Session creation, claiming, status
│   │   ├── upload_service.dart          # Multipart upload, retry logic
│   │   ├── storage_service.dart         # Secure token storage, device ID
│   │   ├── websocket_service.dart       # Real-time updates (future)
│   │   └── local_queue_service.dart     # Offline queueing
│   ├── providers/                       # Riverpod providers
│   │   ├── auth_provider.dart
│   │   ├── capture_provider.dart
│   │   ├── upload_provider.dart
│   │   └── device_provider.dart
│   ├── screens/
│   │   ├── auth/
│   │   │   ├── login_screen.dart
│   │   │   └── login_provider.dart
│   │   ├── capture/
│   │   │   ├── qr_scanner_screen.dart
│   │   │   ├── document_capture_screen.dart
│   │   │   ├── capture_preview_screen.dart
│   │   │   ├── upload_status_screen.dart
│   │   │   └── capture_providers.dart
│   │   ├── home/
│   │   │   ├── home_screen.dart
│   │   │   ├── recent_scans_widget.dart
│   │   │   └── home_provider.dart
│   │   └── settings/
│   │       ├── settings_screen.dart
│   │       └── device_management_screen.dart
│   ├── widgets/
│   │   ├── common/
│   │   │   ├── loading_overlay.dart
│   │   │   ├── error_dialog.dart
│   │   │   └── custom_button.dart
│   │   ├── capture/
│   │   │   ├── confidence_badge.dart
│   │   │   └── risk_flag_widget.dart
│   │   └── form/
│   │       ├── form_field_input.dart
│   │       └── multi_select_field.dart
│   ├── utils/
│   │   ├── extensions.dart              # String, DateTime extensions
│   │   ├── validators.dart              # Form validators
│   │   ├── logger.dart                  # Structured logging
│   │   └── error_handler.dart           # Error parsing, user-friendly messages
│   └── constants/
│       ├── api_endpoints.dart
│       ├── app_strings.dart
│       └── regex_patterns.dart
├── test/
│   ├── unit/
│   │   ├── services/
│   │   └── providers/
│   └── integration/
│       └── capture_flow_test.dart
├── pubspec.yaml
└── README.md
```

### 6.2 Key Packages

```yaml
# pubspec.yaml

dependencies:
  flutter:
    sdk: flutter
  
  # Core
  riverpod: ^2.4.0
  riverpod_generator: ^2.3.0
  
  # Networking
  dio: ^5.3.0
  retrofit: ^4.1.0
  retrofit_generator: ^8.1.0
  
  # Auth & Storage
  flutter_secure_storage: ^9.0.0
  jwt_decoder: ^2.0.1
  
  # Camera & Documents
  camera: ^0.10.5+5
  image_picker: ^1.0.5
  image: ^4.1.0
  document_scanner_flutter: ^0.0.10  # or custom implementation
  
  # QR
  mobile_scanner: ^3.5.0
  
  # Real-time
  web_socket_channel: ^2.4.0
  
  # UI
  flutter_riverpod: ^2.4.0
  go_router: ^12.0.0
  
  # Utilities
  uuid: ^4.0.0
  intl: ^0.19.0
  logger: ^2.0.0
  
  # Error tracking (optional)
  sentry_flutter: ^7.8.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
  build_runner: ^2.4.0
  retrofit_generator: ^8.1.0
  riverpod_generator: ^2.3.0
  mockito: ^5.4.0
  test: ^1.24.0
```

---

## 7. DETAILED FEATURE SPECIFICATION: MVP (Weeks 0–12)

### 7.1 User Authentication

**Flows**:
1. **Login**: Username + password → JWT token + refresh token + device registration.
2. **Token Refresh**: Auto-refresh access token 1 minute before expiry.
3. **Logout**: Revoke refresh token on server, clear local storage.
4. **Device Binding**: Refresh token is tied to device ID; prevents token reuse on other devices.

**Implementation Notes**:
- Secure storage for tokens (flutter_secure_storage with OS-level encryption).
- Auto-login on app restart if refresh token is valid.
- Handle token refresh failures gracefully; force re-login if refresh token is revoked.

---

### 7.2 QR-Based Capture Session Handshake

**Flow**:
1. User clicks "Scan with phone" on web JV form.
2. Web backend: `POST /api/v1/capture-sessions` → returns QR payload.
3. Web shows modal with QR code + "Waiting for phone…" + Cancel button.
4. Mobile: User taps "Scan for JV" → QR scanner opens.
5. Mobile scans QR → extracts `session_id` + `one_time_token`.
6. Mobile: `POST /api/v1/capture-sessions/{session_id}/claim` with token.
7. Backend validates, marks session as claimed.
8. Mobile transitions to camera capture screen.

**UI/UX Details**:
- QR scanner should have:
  - Overlay guides (square frame).
  - "Allow camera access" permission request.
  - Torch toggle (for low-light).
  - Close/cancel button.
- After successful scan:
  - Show "Session claimed ✓" briefly.
  - Transition to document capture screen.
- If claim fails:
  - Show error modal: "QR invalid" or "Session expired (5 min timeout)".
  - Option to retry or go back.

---

### 7.3 Multi-Page Document Capture

**Features**:
- Auto-crop: Detect document edges and crop automatically.
- De-skew: Correct angle/tilt.
- Glare detection: Warn if photo has glare; suggest retake.
- Multi-page: Add multiple photos as pages.
- Preview: Thumbnail of each page; swipe to review.
- Retake: Delete and recapture a single page.

**Libraries**:
- Camera: Official Flutter plugin.
- ML Kit Vision (for auto-crop, document detection).
- Optionally: `document_scanner_flutter` or build custom pipeline using OpenCV (if needed).

**Workflow**:
1. Camera opens in portrait mode (optimized for bills).
2. User frames document within guide overlay.
3. "Capture" button → snaps photo.
4. Post-processing (crop, de-skew, quality check).
5. Preview thumbnail → show option to "Confirm" or "Retake".
6. If confirmed, add to page list.
7. User can "Add another page" or "Done – Next" to upload.
8. Summary screen: Show all pages, allow delete/re-order.

---

### 7.4 Secure Upload with Retry Logic

**Features**:
- Multipart form submission (preserves page order).
- Compute SHA-256 checksum on device (for integrity).
- Retry on failure (exponential backoff, max 3 retries).
- Cancel upload mid-stream.
- Show progress bar (bytes uploaded / total).

**Offline Handling**:
- If network is unavailable during upload:
  - Queue the capture locally (encrypted).
  - Retry when network is available.
  - UI shows "Queued – will retry".
- If upload succeeds but session has expired:
  - Save as "unlinked scan".
  - Offer to manually link to a JV later (Phase 2).

**Endpoint**: `POST /api/v1/capture-sessions/{session_id}/upload`

---

### 7.5 Status Tracking & Real-Time Updates

**Mechanism**:
- **Preferred**: WebSocket (`/ws/capture-sessions/{session_id}`).
- **Fallback**: Polling (`GET /api/v1/capture-sessions/{session_id}` every 2 sec).

**Status Flow**:
1. Mobile uploads → status: `uploaded`.
2. Backend enqueues extraction job → status: `extracting`.
3. Worker processes OCR → status: `extracted`.
4. Web auto-fills JV form → status: `delivered`.

**UI/UX**:
- Modal shows progress steps:
  - ✓ Captured
  - ✓ Uploaded (with file size)
  - ⏳ Processing… (optional: progress %)
  - ✓ Done

- Once done:
  - Show thumbnail of first page.
  - "Go to web app" button (opens web link, or instruction to check web).

---

### 7.6 Scan History & Management

**Screen**:
- List of recent scans (past 7 days).
- Each item shows:
  - Thumbnail of first page.
  - Vendor name (if extracted).
  - Date captured.
  - Status badge (pending, completed, failed).
  - "View details" or "Delete" action.

**Storage**:
- Local DB (SQLite or Hive) for offline access.
- Sync with backend periodically (pull recent scans from server).
- Deletion only from local; backend retains audit trail.

---

## 8. PHASE 1 ROADMAP (Weeks 13–24)

### 8.1 Push Notifications

- Device registration endpoint.
- FCM/APNs setup.
- Web can trigger "Capture for JV" push instead of QR.
- Mobile notification handler: tap → claim session → open camera.

### 8.2 Offline Queue & Batch Sync

- Queue captures locally (encrypted SQLite).
- Background sync when network available.
- Batch upload (multiple documents in one request for efficiency).
- Conflict handling: if session expired, create unlinked scan.

### 8.3 Vendor Template Learning

- Track user corrections to extracted fields.
- Build vendor-specific OCR templates.
- Next time same vendor is scanned, use better extraction.
- Privacy: templates are company-scoped.

### 8.4 Expense Reporting

- New screen: "Create Expense Report".
- User captures multiple receipts, bundles them.
- Mobile creates a draft expense report.
- Web approvers review and submit.

### 8.5 Approval Workflow on Mobile

- Notifications for pending JVs waiting on user's approval.
- Mobile reviewer can view JV details + attached scan.
- Approve/reject/request changes from mobile.
- Approval logged and audit-trailed.

---

## 9. SECURITY CHECKLIST

### 9.1 Mobile Device

- [ ] Tokens stored in secure storage (encrypted by OS).
- [ ] No tokens logged or printed to console.
- [ ] No sensitive data cached in SharedPreferences.
- [ ] Biometric re-auth for sensitive operations (optional, Phase 2).
- [ ] Device ID tied to refresh token.
- [ ] Captures stored in app sandbox (not gallery).

### 9.2 Network

- [ ] All requests over HTTPS/TLS.
- [ ] Certificate pinning (optional, Phase 2).
- [ ] Timeout: 30 seconds for normal requests, 2 minutes for uploads.
- [ ] Retry logic with exponential backoff.

### 9.3 Backend

- [ ] JWT validation on every request.
- [ ] Content-type allowlist (image/jpeg, image/png, application/pdf).
- [ ] File size limits enforced.
- [ ] Malware scan on upload (ClamAV).
- [ ] Rate limiting per user/device.
- [ ] Audit logging for all actions.

### 9.4 Data & Compliance

- [ ] Documents encrypted at rest (S3 SSE, MinIO encryption).
- [ ] Signed URLs with 1-hour TTL for previews.
- [ ] GDPR: Right to deletion (hard delete from S3 + DB, after retention period).
- [ ] Audit trail: Immutable (insert-only, never update/delete).

---

## 10. DEPLOYMENT & INFRASTRUCTURE

### 10.1 Environments

| Env | Mobile | Backend | Storage | Notes |
|-----|--------|---------|---------|-------|
| Dev | Local APK/IPA | Django local | Local FS | Fast iteration, fake OCR |
| Stage | App TestFlight (iOS) / Beta (Android) | Django on VM | MinIO or Local | Semi-real OCR, staging data |
| Prod | App Store / Play Store | Django on server | S3 + CloudFront | Real OCR (cloud), HA setup |

### 10.2 CI/CD Pipeline

**Mobile**:
- PR: Unit tests, linting.
- Merge to main: Build APK/IPA, upload to TestFlight/Play Console Beta.
- Release: Promote to production.

**Backend**:
- PR: Unit + integration tests, linting.
- Merge: Deploy to staging, run smoke tests.
- Release: Deploy to production.

### 10.3 Monitoring & Alerts

- **Backend**: Sentry, CloudWatch / ELK, Prometheus.
- **Mobile**: Sentry (client-side crashes).
- **Key Metrics**:
  - Session success rate (% captured → delivered).
  - Extraction latency (p50, p95, p99).
  - Upload failure rate.
  - API errors (5xx, auth failures).

---

## 11. TESTING STRATEGY

### 11.1 Unit Tests (Backend)

- Token generation/validation.
- Session state transitions.
- Permission checks (company_id, user_id).
- Upload validation (size, content-type).
- Field extraction parsing.

### 11.2 Integration Tests (Backend)

- Full flow: Web creates session → mobile claims → uploads → extraction → web receives.
- Concurrent sessions (200 simultaneous users).
- Rate limiting enforcement.
- Offline retry flow.

### 11.3 Security Tests (Backend)

- Token replay attacks.
- Cross-company access attempts.
- Oversized upload rejection.
- Malformed JSON rejection.
- Device-binding validation.

### 11.4 E2E Tests (Mobile + Backend)

- Login flow.
- QR scan + claim + capture + upload.
- Real-time status updates.
- Error recovery (network drop, session expiry, etc.).

---

## 12. DEVELOPMENT ROADMAP (Week by Week)

### **Phase 0: Foundation (Weeks 0–2)**

- [ ] Flutter project setup, dependency management.
- [ ] Auth service (login, token refresh, device binding).
- [ ] Secure storage (tokens, device ID).
- [ ] API client (Dio + interceptors).
- [ ] Basic error handling.
- [ ] Unit tests for auth service.

### **Phase 1: Capture Session & QR (Weeks 3–4)**

- [ ] Backend: CaptureSession model + CRUD endpoints.
- [ ] Backend: QR generation (session_id + one_time_token).
- [ ] Mobile: QR scanner screen.
- [ ] Mobile: Session claim endpoint.
- [ ] Integration tests.

### **Phase 2: Document Capture & Upload (Weeks 5–7)**

- [ ] Mobile: Camera integration (auto-crop, de-skew, glare detection).
- [ ] Mobile: Multi-page capture flow.
- [ ] Mobile: Multipart upload with retry.
- [ ] Backend: Upload endpoint, malware scan, checksum validation.
- [ ] Mobile: Upload progress UI.
- [ ] E2E tests.

### **Phase 3: OCR & Extraction (Weeks 8–10)**

- [ ] Backend: Celery job for extraction.
- [ ] Backend: OCR provider (local Tesseract or cloud Vision).
- [ ] Backend: Field extraction + confidence scoring.
- [ ] Backend: JV draft suggestion + mapping rules.
- [ ] Testing on real invoices.

### **Phase 4: Real-Time Updates & Status (Weeks 11–12)**

- [ ] Backend: WebSocket or SSE for real-time updates.
- [ ] Mobile: Status tracking screen.
- [ ] Mobile: Polling fallback.
- [ ] Mobile: Scan history screen.
- [ ] Beta testing with real users.

### **Phase 5: Polish & Launch (Weeks 12–13)**

- [ ] Bug fixes, performance optimization.
- [ ] App store submission (TestFlight, Play Console).
- [ ] Documentation.
- [ ] Launch!

---

## 13. RECOMMENDATIONS & BEST PRACTICES

### 13.1 Technical Decisions

1. **Flutter for mobile**: Single codebase, strong ecosystem, fast time-to-market.
2. **Riverpod for state**: Clean, testable, great async support.
3. **Dio for HTTP**: Better than http, great interceptor support.
4. **QR over push (MVP)**: Push adds complexity (FCM/APNs setup); QR is sufficient and more reliable.
5. **Pluggable OCR**: Design abstraction for OCR provider (local/cloud) to switch easily.
6. **Rules-first mapping**: Use deterministic rules for JV lines; AI assists when rules are uncertain.

### 13.2 Security Mindset

- **Zero trust**: Validate everything (JWT, company_id, content-type, file size).
- **Audit everything**: Every action logged immutably.
- **Encrypt sensitive**: Tokens in secure storage, documents at rest.
- **Fail securely**: On error, deny access; don't fall back to insecure defaults.

### 13.3 UX Principles

- **Progressive disclosure**: Show confidence flags only when < 80%; don't scare users.
- **Trust indicators**: Show "why this account was suggested" + image evidence.
- **Graceful degradation**: If OCR is slow, show progress; if it fails, allow manual JV creation.
- **Offline-first thinking**: Queue captures locally; sync when possible.

### 13.4 Product Roadmap Philosophy

- **MVP tight, opinionated**: Camera → QR → upload → draft JV. Nothing more.
- **Early wins matter**: Users must feel the value in weeks 1–4 (scanning + auto-fill works).
- **Iterate on feedback**: Phase 1 roadmap is flexible; listen to users.
- **Never auto-post early**: Auditors and finance teams need trust first.

---

## 14. SUCCESS METRICS (Track These)

**Business**:
- % of JVs created via mobile scan vs. manual entry.
- Time saved per JV (manual entry ~5 min → scan ~2 min).
- User adoption (% of finance users using mobile).

**Technical**:
- Extraction accuracy (% of fields correct without user edit).
- Session success rate (% of scans → delivered to web).
- Latency (scan → web auto-fill in < 30 sec).
- Error rate (% of uploads failing).

**Product**:
- User satisfaction (NPS, in-app ratings).
- Churn rate (% of users who try once and don't return).
- Feature requests (to prioritize Phase 1 work).

---

## APPENDIX A: Example Extraction JSON

```json
{
  "session_id": "a1b2c3d4-e5f6-4a5b-9c1d-2e3f4a5b6c7d",
  "status": "extracted",
  "document_type": "supplier_invoice",
  "overall_confidence": 0.87,
  "fields": {
    "supplier_name": {
      "value": "ABC Traders Ltd",
      "confidence": 0.94,
      "evidence": {
        "page": 1,
        "bbox": [120, 80, 420, 120],
        "matched_text": "ABC Traders Ltd"
      }
    },
    "invoice_date": {
      "value": "2025-12-13",
      "confidence": 0.91,
      "evidence": {
        "page": 1,
        "bbox": [600, 80, 800, 120],
        "matched_text": "13/12/2025"
      }
    },
    "invoice_no": {
      "value": "INV-1209",
      "confidence": 0.98,
      "evidence": {
        "page": 1,
        "bbox": [120, 150, 300, 190],
        "matched_text": "INV-1209"
      }
    },
    "subtotal": {
      "value": 10000.00,
      "confidence": 0.88,
      "evidence": {
        "page": 1,
        "bbox": [650, 450, 800, 490],
        "matched_text": "10,000"
      }
    },
    "tax_amount": {
      "value": 1500.00,
      "confidence": 0.80,
      "evidence": {
        "page": 1,
        "bbox": [650, 500, 800, 540],
        "matched_text": "VAT 1500"
      }
    },
    "total_amount": {
      "value": 11500.00,
      "confidence": 0.95,
      "evidence": {
        "page": 1,
        "bbox": [650, 560, 800, 600],
        "matched_text": "Total 11,500"
      }
    }
  },
  "suggested_jv_lines": [
    {
      "debit_credit": "DR",
      "gl_code": "5105",
      "gl_name": "Office Supplies Expense",
      "amount": 10000.00,
      "cost_center": null,
      "project_code": null,
      "confidence": 0.72,
      "mapping_reason": "Keyword match 'stationery, paper' in invoice items + vendor category 'office supplies'"
    },
    {
      "debit_credit": "DR",
      "gl_code": "2110",
      "gl_name": "VAT Input Tax",
      "amount": 1500.00,
      "cost_center": null,
      "project_code": null,
      "confidence": 0.82,
      "mapping_reason": "VAT amount detected on supplier invoice; applies to input tax"
    },
    {
      "debit_credit": "CR",
      "gl_code": "2001",
      "gl_name": "Accounts Payable - ABC Traders Ltd",
      "amount": 11500.00,
      "cost_center": null,
      "project_code": null,
      "confidence": 0.98,
      "mapping_reason": "Document type 'supplier_invoice'; vendor identified in master data; credit AP"
    }
  ],
  "risk_flags": [
    {
      "flag": "low_confidence_field",
      "field": "tax_amount",
      "confidence": 0.80,
      "message": "Tax amount confidence is 80%. Please verify the extracted value."
    },
    {
      "flag": "missing_line_items",
      "message": "No line-item detail extracted (Phase 2 feature). Manual review recommended."
    }
  ],
  "preview_urls": {
    "page_1": "https://s3.example.com/signed-url?expires=3600"
  }
}
```

---

## APPENDIX B: Questions to Resolve Before Coding

1. **OCR Provider**: Local (Tesseract) or cloud (Google Vision, Azure)? Trade-off: cost vs. accuracy.
2. **Real-time Updates**: WebSocket from day 1, or polling? (Recommend: polling for MVP, WebSocket in Phase 1.)
3. **File Storage**: S3, MinIO, or local filesystem? (Recommend: MinIO for dev, S3 for prod.)
4. **Extraction Latency**: Target 5 sec (local OCR) or 30 sec (cloud OCR)? (Impacts user experience.)
5. **Device Registration**: Require device name / push token on login, or optional? (Recommend: optional for MVP.)
6. **Tax Handling**: Is VAT always input tax, or context-dependent? (Clarify with finance team.)
7. **Vendor Matching**: Exact match, fuzzy match, or AI-based? (Recommend: exact first, fuzzy in Phase 2.)

---

## APPENDIX C: Glossary

- **CaptureSession**: Short-lived (5 min) binding between web JV form and mobile capture.
- **One-time Token**: Random 32-byte secret, hashed on server, burned after claim.
- **Device ID**: UUID tied to refresh token, prevents token reuse on other devices.
- **Extraction**: OCR + field parsing + AI mapping to produce draft JV lines.
- **Confidence**: Float 0.0–1.0, how sure the system is about extracted value.
- **Evidence**: Coordinates + text snippet showing where value came from in image.
- **Mapping Reason**: Human-readable explanation of why a GL was suggested.
- **Risk Flag**: Warning about low confidence, missing data, or unusual patterns.

---

**End of Specification**
