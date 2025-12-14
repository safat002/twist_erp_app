# Critical Fixes & Clarifications — Twist ERP Mobile App Spec

**Date**: December 13, 2025  
**Status**: Response to production review feedback  
**Impact**: Architecture, API design, security hardening, platform generalization

---

## ISSUE 1: Backend Routes Don't Match API Spec

### The Problem

**Spec says**:
```
POST /api/v1/capture-sessions          # Create session
POST /api/v1/capture-sessions/{id}/claim
POST /api/v1/capture-sessions/{id}/upload
GET /api/v1/capture-sessions/{id}
```

**Current DRF code implements**:
```python
@action(detail=False, methods=['post'])
def create_session(self, request):
    ...
```

This generates:
```
POST /api/v1/capture-sessions/create_session/  ❌ WRONG
```

### The Fix

Use **standard DRF CRUD** instead of `@action`:

```python
# models/capture.py — CaptureSession unchanged

# serializers/capture.py
class CaptureSessionCreateSerializer(serializers.Serializer):
    intent = serializers.CharField(max_length=50)
    unit_id = serializers.UUIDField(required=False, allow_null=True)

class CaptureSessionResponseSerializer(serializers.ModelSerializer):
    qr_payload = serializers.SerializerMethodField()
    
    class Meta:
        model = CaptureSession
        fields = ['id', 'status', 'expires_at', 'qr_payload', 'intent']
        read_only_fields = ['id', 'status', 'expires_at']
    
    def get_qr_payload(self, obj):
        # Return custom scheme, not HTTPS URL
        return f"twisterp://capture/{obj.id}/{obj.one_time_token_hash[:32]}"

# views/capture.py — Use standard ViewSet
class CaptureSessionViewSet(viewsets.ModelViewSet):
    queryset = CaptureSession.objects.all()
    permission_classes = [IsAuthenticated]
    
    def get_serializer_class(self):
        if self.action == 'create':
            return CaptureSessionCreateSerializer
        return CaptureSessionResponseSerializer
    
    def get_queryset(self):
        return CaptureSession.objects.filter(user=self.request.user)
    
    def create(self, request, *args, **kwargs):
        """POST /api/v1/capture-sessions"""
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        intent = serializer.validated_data['intent']
        unit_id = serializer.validated_data.get('unit_id')
        
        # ... session creation logic (same as before)
        
        return Response(
            CaptureSessionResponseSerializer(session, context={'request': request}).data,
            status=status.HTTP_201_CREATED
        )
    
    def retrieve(self, request, *args, **kwargs):
        """GET /api/v1/capture-sessions/{id}"""
        session = self.get_object()
        serializer = self.get_serializer(session)
        return Response(serializer.data)
    
    def partial_update(self, request, *args, **kwargs):
        """PATCH /api/v1/capture-sessions/{id} — Status updates"""
        session = self.get_object()
        if 'status' in request.data:
            session.status = request.data['status']
            session.save()
        return Response(self.get_serializer(session).data)
    
    # Custom actions for non-CRUD operations
    @action(detail=True, methods=['post'])
    def claim(self, request, pk=None):
        """POST /api/v1/capture-sessions/{id}/claim"""
        # ... claim logic (same as before)
    
    @action(detail=True, methods=['post'])
    def upload(self, request, pk=None):
        """POST /api/v1/capture-sessions/{id}/upload"""
        # ... upload logic (same as before)
    
    @action(detail=True, methods=['post'])
    def cancel(self, request, pk=None):
        """POST /api/v1/capture-sessions/{id}/cancel"""
        # ... cancel logic (same as before)

# urls.py
router = DefaultRouter()
router.register(r'capture-sessions', CaptureSessionViewSet, basename='capture-session')

urlpatterns = [
    path('api/v1/', include(router.urls)),
]
```

**Result**:
```
✅ POST /api/v1/capture-sessions            # Create
✅ GET /api/v1/capture-sessions/{id}/       # Retrieve
✅ PATCH /api/v1/capture-sessions/{id}/     # Status updates
✅ POST /api/v1/capture-sessions/{id}/claim/
✅ POST /api/v1/capture-sessions/{id}/upload/
✅ POST /api/v1/capture-sessions/{id}/cancel/
```

---

## ISSUE 2: One-Time Token in HTTPS Query String is Dangerous

### The Problem

**Current approach**:
```
https://erp.example.com/capture?session_id=...&token=...
```

**Leaks into**:
- Reverse proxy logs (CloudFront, ALB, nginx)
- Browser history
- Referrer headers (cross-origin requests)
- Screenshots/recordings (compliance nightmare)
- Browser crash dumps
- Network monitoring tools

This violates **PCI DSS, HIPAA, SOX** compliance standards.

### The Fix

**Use custom URI scheme** for sensitive tokens:

```python
# Backend: Generate custom scheme QR payload
class CaptureSessionResponseSerializer(serializers.ModelSerializer):
    qr_payload = serializers.SerializerMethodField()
    
    class Meta:
        model = CaptureSession
        fields = ['id', 'status', 'expires_at', 'qr_payload', 'intent']
    
    def get_qr_payload(self, obj):
        # Custom scheme: twisterp://capture/<session_id>/<token_hash_prefix>
        # Token hash prefix allows mobile to verify without exposing full token
        token_prefix = obj.one_time_token_hash[:16]  # First 16 chars of hash
        return f"twisterp://capture/{obj.id}/{token_prefix}"
```

**Mobile: Handle custom scheme**

```dart
// lib/main.dart
GoRouter _buildRouter(WidgetRef ref) {
  return GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) {
          // Handle deep links from QR
          final uri = state.uri;
          if (uri.scheme == 'twisterp' && uri.host == 'capture') {
            final sessionId = uri.pathSegments.isNotEmpty ? uri.pathSegments[0] : null;
            final tokenPrefix = uri.pathSegments.length > 1 ? uri.pathSegments[1] : null;
            
            if (sessionId != null && tokenPrefix != null) {
              // Navigate to claim screen with session data
              return '/capture/claim?session_id=$sessionId&token_prefix=$tokenPrefix';
            }
          }
          return null;
        },
      ),
      GoRoute(
        path: '/capture/claim',
        builder: (context, state) {
          final sessionId = state.uri.queryParameters['session_id'];
          final tokenPrefix = state.uri.queryParameters['token_prefix'];
          return ClaimSessionScreen(sessionId: sessionId, tokenPrefix: tokenPrefix);
        },
      ),
      // ... other routes
    ],
  );
}
```

**Claim flow**:
1. Mobile opens custom scheme → extracts session_id + token_prefix
2. User confirms: "Claim this session?"
3. Mobile uses **full stored token** (from QR scan storage) for claim
4. Backend verifies: hash(token) matches session.one_time_token_hash

**If opening via web fallback**:
```dart
// Fallback: If app not installed, QR links to web
// Web shows: "Download app, then retry" + session_id (no token in web URL)
// User must scan QR in mobile app to get token
```

**Security benefits**:
- ✅ Token never appears in HTTP(S) URLs
- ✅ Not logged by proxies, browsers, or monitoring
- ✅ Only exists in app memory + device secure storage
- ✅ Compliant with enterprise security standards

---

## ISSUE 3: Token Encoding Mismatch (Base64url vs. Hex)

### The Problem

**Spec**: "base64url token in QR"  
**Code**: `bytes.fromhex(one_time_token)` expects hex

### The Fix

**Standardize on base64url** (better for QR + web-safe):

```python
# Backend: Generate token
import secrets
from django.utils.encoding import force_str
from base64 import urlsafe_b64encode, urlsafe_b64decode
import hashlib

class CaptureSessionViewSet(viewsets.ModelViewSet):
    def create(self, request, *args, **kwargs):
        # Generate random 32-byte token
        token_bytes = secrets.token_bytes(32)
        
        # Encode as base64url for QR/URL safety
        token_b64url = force_str(urlsafe_b64encode(token_bytes).rstrip(b'='))
        
        # Hash for server-side storage
        token_hash = hashlib.sha256(token_bytes).hexdigest()
        
        expires_at = timezone.now() + timedelta(minutes=5)
        
        session = CaptureSession.objects.create(
            user=request.user,
            company=request.user.profile.company,
            unit=unit,
            status='created',
            intent=intent,
            one_time_token_hash=token_hash,  # Store hash
            expires_at=expires_at
        )
        
        # QR payload with base64url token
        qr_payload = f"twisterp://capture/{session.id}/{token_b64url}"
        
        return Response({
            'session_id': str(session.id),
            'qr_payload': qr_payload,
            'expires_at': expires_at.isoformat(),
        }, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=['post'])
    def claim(self, request, pk=None):
        """Claim session with base64url token"""
        session = self.get_object()
        
        serializer = ClaimSessionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        token_b64url = serializer.validated_data['one_time_token']
        device_id = serializer.validated_data['device_id']
        
        try:
            # Decode base64url → bytes
            token_bytes = urlsafe_b64decode(token_b64url + '==')  # Re-pad if needed
            
            # Hash and verify
            token_hash = hashlib.sha256(token_bytes).hexdigest()
            
            if token_hash != session.one_time_token_hash:
                return Response({'error': 'Invalid token'}, status=status.HTTP_400_BAD_REQUEST)
        
        except Exception as e:
            return Response({'error': f'Token decode failed: {str(e)}'}, status=status.HTTP_400_BAD_REQUEST)
        
        # ... rest of claim logic
```

**Mobile: Handle base64url**

```dart
// lib/services/capture_service.dart
class CaptureService {
  Future<ClaimResponse> claimSession({
    required String sessionId,
    required String oneTimeTokenBase64Url,  // From QR scan
    required String deviceId,
  }) async {
    return await _apiClient.claimSession(
      sessionId,
      ClaimSessionRequest(
        oneTimeToken: oneTimeTokenBase64Url,  // Send as-is
        deviceId: deviceId,
      ),
    );
  }
}

// lib/screens/capture/qr_scanner_screen.dart
class QRScannerScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MobileScanner(
      onDetect: (capture) {
        final List<Barcode> barcodes = capture.barcodes;
        for (final barcode in barcodes) {
          if (barcode.rawValue != null) {
            final uri = Uri.parse(barcode.rawValue!);
            
            // Parse custom scheme: twisterp://capture/<session_id>/<token_b64url>
            if (uri.scheme == 'twisterp' && uri.host == 'capture') {
              final sessionId = uri.pathSegments.isNotEmpty ? uri.pathSegments[0] : null;
              final tokenB64url = uri.pathSegments.length > 1 ? uri.pathSegments[1] : null;
              
              if (sessionId != null && tokenB64url != null) {
                // Token is already base64url encoded; pass directly to claim
                _claimAndCapture(context, sessionId, tokenB64url);
              }
            }
          }
        }
      },
    );
  }
  
  void _claimAndCapture(BuildContext context, String sessionId, String tokenB64url) {
    // Use token as-is (base64url already)
    // ...
  }
}
```

---

## MISSING PIECE 1: First-Class JournalVoucherDraft Object

### Current Gap

Right now:
```python
DocumentExtraction
├─ structured_json: {...}  # All data crammed here
├─ overall_confidence: 0.87
└─ extracted_at: timestamp
```

This makes it hard to:
- Query draft JVs by status/approver/vendor
- Track corrections for learning
- Enforce GL validation rules per company
- Support approvals workflow
- Audit who edited what field

### The Fix

**Add explicit JV Draft model**:

```python
# models/capture.py

class JournalVoucherDraft(models.Model):
    """AI-suggested JV draft, awaiting human review + approval."""
    
    STATUS_CHOICES = [
        ('draft', 'Draft'),
        ('pending_review', 'Pending Review'),
        ('approved', 'Approved'),
        ('rejected', 'Rejected'),
        ('posted', 'Posted'),
        ('reversed', 'Reversed'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    
    # Links
    company = models.ForeignKey(Company, on_delete=models.PROTECT)
    unit = models.ForeignKey(Unit, on_delete=models.PROTECT, null=True)
    extraction = models.OneToOneField(DocumentExtraction, on_delete=models.CASCADE, related_name='jv_draft')
    capture_session = models.ForeignKey(CaptureSession, on_delete=models.CASCADE, related_name='jv_draft')
    
    # Status
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='draft')
    
    # Header fields
    vendor_id = models.ForeignKey(Vendor, null=True, blank=True, on_delete=models.SET_NULL)
    vendor_name = models.CharField(max_length=255)  # Even if not in master data
    voucher_date = models.DateField()
    reference_no = models.CharField(max_length=100)
    narration = models.TextField()
    
    # Totals
    total_debit = models.DecimalField(max_digits=15, decimal_places=2)
    total_credit = models.DecimalField(max_digits=15, decimal_places=2)
    currency = models.CharField(max_length=3, default='BDT')
    
    # AI Confidence & Reason
    overall_confidence = models.FloatField()
    extracted_source = models.CharField(max_length=50, help_text="extraction_version")
    
    # Audit
    created_by = models.ForeignKey(User, on_delete=models.PROTECT, related_name='jv_drafts_created')
    created_at = models.DateTimeField(auto_now_add=True)
    updated_by = models.ForeignKey(User, null=True, blank=True, on_delete=models.SET_NULL, related_name='jv_drafts_updated')
    updated_at = models.DateTimeField(auto_now=True)
    
    # Approvals
    approved_by = models.ForeignKey(User, null=True, blank=True, on_delete=models.SET_NULL, related_name='jv_drafts_approved')
    approved_at = models.DateTimeField(null=True, blank=True)
    approval_notes = models.TextField(null=True, blank=True)
    
    # Reversals (if posted)
    posted_as_jv_id = models.CharField(max_length=50, null=True, blank=True, help_text="JV ID in GL")
    posted_at = models.DateTimeField(null=True, blank=True)
    reversal_jv_id = models.CharField(max_length=50, null=True, blank=True)
    
    class Meta:
        db_table = 'journal_voucher_drafts'
        indexes = [
            models.Index(fields=['company', 'status', 'created_at']),
            models.Index(fields=['approved_by', 'status']),
        ]
    
    def is_balanced(self):
        return self.total_debit == self.total_credit


class JournalVoucherLine(models.Model):
    """Individual line in a JV draft."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    jv_draft = models.ForeignKey(JournalVoucherDraft, on_delete=models.CASCADE, related_name='lines')
    
    # Account
    debit_credit = models.CharField(max_length=2, choices=[('DR', 'Debit'), ('CR', 'Credit')])
    gl_code = models.CharField(max_length=50)
    gl_name = models.CharField(max_length=255)
    
    # Amount & tax
    amount = models.DecimalField(max_digits=15, decimal_places=2)
    tax_code = models.CharField(max_length=50, null=True, blank=True)
    tax_amount = models.DecimalField(max_digits=15, decimal_places=2, default=0)
    
    # Dimensions
    cost_center = models.CharField(max_length=50, null=True, blank=True)
    project_code = models.CharField(max_length=50, null=True, blank=True)
    
    # AI Explanation
    confidence = models.FloatField()
    mapping_reason = models.TextField(help_text="Why this GL was suggested")
    
    # Evidence: Link to extracted field
    extracted_field_key = models.CharField(max_length=100, null=True, blank=True)
    evidence_json = models.JSONField(null=True, blank=True, help_text="bbox, page, matched_text")
    
    # User edits
    user_edited = models.BooleanField(default=False)
    original_amount = models.DecimalField(max_digits=15, decimal_places=2, null=True, blank=True)
    
    class Meta:
        db_table = 'journal_voucher_lines'
    
    def __str__(self):
        return f"{self.debit_credit} {self.gl_code} {self.amount}"


class JournalVoucherCorrection(models.Model):
    """User corrections to AI suggestions (for learning)."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    jv_draft = models.ForeignKey(JournalVoucherDraft, on_delete=models.CASCADE, related_name='corrections')
    
    field_key = models.CharField(max_length=100, help_text="Which field was corrected")
    original_value = models.TextField(help_text="What AI suggested")
    corrected_value = models.TextField(help_text="What user changed it to")
    reason = models.TextField(null=True, blank=True, help_text="Why user corrected it")
    
    corrected_by = models.ForeignKey(User, on_delete=models.PROTECT)
    corrected_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        db_table = 'journal_voucher_corrections'
```

**Extraction task now builds JV Draft**:

```python
# tasks.py
@shared_task
def extract_document(self, document_id, session_id):
    document = CapturedDocument.objects.get(id=document_id)
    session = CaptureSession.objects.get(id=session_id)
    
    try:
        # Extract fields (same as before)
        extraction_result = extract_document_ocr(...)
        extraction = DocumentExtraction.objects.create(...)
        
        # NEW: Build JV Draft from extraction
        jv_draft = build_jv_draft_from_extraction(extraction, session)
        
        # ... rest of task
    
    except Exception as e:
        # ... error handling


def build_jv_draft_from_extraction(extraction, session):
    """Convert extraction → JV draft."""
    
    fields = extraction.structured_json['fields']
    
    # Header
    vendor = fields.get('supplier_name', {})
    jv_draft = JournalVoucherDraft.objects.create(
        company=session.company,
        unit=session.unit,
        extraction=extraction,
        capture_session=session,
        status='draft',
        vendor_name=vendor.get('value', 'Unknown'),
        voucher_date=parse_date(fields.get('invoice_date', {}).get('value')),
        reference_no=fields.get('invoice_no', {}).get('value', ''),
        narration=f"Invoice {fields.get('invoice_no', {}).get('value', '')} from {vendor.get('value', 'Unknown')}",
        overall_confidence=extraction.overall_confidence,
        extracted_source=extraction.extractor_version,
        created_by=session.user,
    )
    
    # Suggested lines (from extraction)
    total_debit = 0
    total_credit = 0
    for line_data in extraction.structured_json['suggested_jv_lines']:
        line = JournalVoucherLine.objects.create(
            jv_draft=jv_draft,
            debit_credit=line_data['debit_credit'],
            gl_code=line_data['gl_code'],
            gl_name=line_data['gl_name'],
            amount=line_data['amount'],
            confidence=line_data['confidence'],
            mapping_reason=line_data['mapping_reason'],
            extracted_field_key=line_data.get('field_key'),
        )
        
        if line.debit_credit == 'DR':
            total_debit += line.amount
        else:
            total_credit += line.amount
    
    jv_draft.total_debit = total_debit
    jv_draft.total_credit = total_credit
    jv_draft.save()
    
    return jv_draft
```

**Web form works with JV Draft object**:

```python
# serializers/jv_draft.py
class JournalVoucherLineSerializer(serializers.ModelSerializer):
    class Meta:
        model = JournalVoucherLine
        fields = ['id', 'debit_credit', 'gl_code', 'gl_name', 'amount', 'confidence', 'mapping_reason', 'evidence_json']

class JournalVoucherDraftSerializer(serializers.ModelSerializer):
    lines = JournalVoucherLineSerializer(many=True, read_only=True)
    
    class Meta:
        model = JournalVoucherDraft
        fields = [
            'id', 'vendor_name', 'voucher_date', 'reference_no', 'narration',
            'total_debit', 'total_credit', 'currency',
            'overall_confidence', 'lines', 'status'
        ]
```

---

## MISSING PIECE 2: Evidence Spans + Field Confidence (Non-Negotiable)

### Why This Matters

If users can't see where AI got a value, they won't trust it. Support will drown in "AI is wrong" tickets.

### Implementation

**Backend: Capture evidence for every field**

```python
class ExtractedField(models.Model):
    """Individual field with evidence."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    extraction = models.ForeignKey(DocumentExtraction, on_delete=models.CASCADE, related_name='extracted_fields')
    
    field_key = models.CharField(max_length=100)
    value_text = models.TextField(null=True, blank=True)
    confidence = models.FloatField()
    
    # Evidence: Where in the image/OCR did this come from?
    evidence_json = models.JSONField(
        help_text="""
        {
          "page": 1,
          "bbox": [x1, y1, x2, y2],  # Bounding box in pixels
          "matched_text": "ABC Traders Ltd",  # Exact text from OCR
          "ocr_confidence": 0.92,  # OCR confidence on this text
          "region_description": "Top-left company header"
        }
        """
    )
    
    normalized_value = models.JSONField(null=True, blank=True)
    
    class Meta:
        db_table = 'extracted_fields'


# OCR service returns evidence
def extract_document_ocr(document_key, page_count, intent):
    """Returns fields WITH evidence."""
    
    extraction_result = {
        'fields': [
            {
                'field_key': 'supplier_name',
                'value': 'ABC Traders Ltd',
                'confidence': 0.94,
                'evidence': {
                    'page': 1,
                    'bbox': [120, 80, 420, 120],          # Pixel coords
                    'matched_text': 'ABC Traders Ltd',     # Exact match
                    'ocr_confidence': 0.96,
                    'region_description': 'Header, upper-left'
                }
            },
            # ... more fields
        ]
    }
    
    return extraction_result
```

**Web UI: Display evidence on hover/click**

```html
<!-- React component example -->
<div class="extraction-result">
  {extraction.fields.map(field => (
    <div key={field.field_key} className="field-row">
      <label>{field.field_key}</label>
      <input 
        value={field.value}
        onClick={() => showEvidencePreview(field)}
      />
      <ConfidenceBadge confidence={field.confidence} />
    </div>
  ))}
  
  {selectedField && (
    <EvidenceModal
      field={selectedField}
      imageUrl={previewUrls[selectedField.evidence.page]}
      bbox={selectedField.evidence.bbox}
      matchedText={selectedField.evidence.matched_text}
    />
  )}
</div>
```

```jsx
function EvidenceModal({ field, imageUrl, bbox, matchedText }) {
  return (
    <div className="modal">
      <h3>{field.field_key}</h3>
      
      {/* Image with highlighted bbox */}
      <div className="image-container">
        <img src={imageUrl} alt="invoice" />
        <div
          className="bbox-overlay"
          style={{
            left: `${bbox[0]}px`,
            top: `${bbox[1]}px`,
            width: `${bbox[2] - bbox[0]}px`,
            height: `${bbox[3] - bbox[1]}px`,
          }}
        />
      </div>
      
      {/* Extracted text */}
      <p className="matched-text">
        Matched from invoice: <strong>{matchedText}</strong>
      </p>
      
      {/* Confidence + reasoning */}
      <p className="reasoning">
        Confidence: {(field.confidence * 100).toFixed(0)}%
        ({field.evidence.region_description})
      </p>
      
      <button onClick={() => editField(field)}>Edit</button>
    </div>
  );
}
```

---

## MISSING PIECE 3: Generic "Capture → Extract → Prefill" Platform

### Current Problem

If you hard-wire this as "JV camera feature," you'll regret it when you want:
- AP invoice scanning
- Expense claim receipts
- GRN/PO matching
- Payroll allowance slips

### The Solution

**Build a generic platform first**:

```python
# models/extraction.py

class DocumentIntent(models.Model):
    """What kind of document is this? Defines extraction rules."""
    
    INTENT_CHOICES = [
        ('supplier_invoice', 'Supplier Invoice'),
        ('expense_voucher', 'Expense Voucher'),
        ('receipt', 'Money Receipt'),
        ('po', 'Purchase Order'),
        ('grn', 'Goods Receipt Note'),
        ('ap_invoice', 'AP Invoice'),
        ('travel_claim', 'Travel Expense Claim'),
        ('payroll_slip', 'Payroll Allowance Slip'),
    ]
    
    code = models.CharField(max_length=50, unique=True)
    label = models.CharField(max_length=100)
    
    # Company-specific rules
    company = models.ForeignKey(Company, on_delete=models.CASCADE)
    
    # Which fields to extract for this intent
    extraction_schema = models.JSONField(
        help_text="""
        {
          "required_fields": ["supplier_name", "invoice_no", "date", "amount"],
          "optional_fields": ["tax", "line_items"],
          "gl_mapping_rules": {
            "supplier_invoice": {
              "expense_gl": "5105",  # Default GL
              "ap_gl": "2001"
            }
          }
        }
        """
    )
    
    # Post-extraction: What form gets prefilled?
    target_form = models.CharField(
        max_length=100,
        help_text="e.g., 'journal_voucher', 'expense_claim', 'ap_invoice'"
    )
    
    # Form field → extraction field mapping
    form_field_mapping = models.JSONField(
        help_text="""
        {
          "vendor_name": "supplier_name",
          "voucher_date": "invoice_date",
          "reference_no": "invoice_no",
          "total": "total_amount",
          "tax": "tax_amount"
        }
        """
    )


class ExtractionTemplate(models.Model):
    """Extraction template for learning from corrections."""
    
    company = models.ForeignKey(Company, on_delete=models.CASCADE)
    intent = models.ForeignKey(DocumentIntent, on_delete=models.CASCADE)
    vendor = models.CharField(max_length=255, null=True, blank=True)
    
    # Template: "For this vendor, always expect these fields in these locations"
    template_json = models.JSONField(
        help_text="Layout info for vendor-specific extraction optimization"
    )
    
    accuracy_score = models.FloatField(default=0.5, help_text="0.0 - 1.0")
    used_count = models.IntegerField(default=0)
    
    class Meta:
        db_table = 'extraction_templates'
        unique_together = [['company', 'intent', 'vendor']]
```

**Extraction task becomes generic**:

```python
@shared_task
def extract_document(self, document_id, session_id):
    document = CapturedDocument.objects.get(id=document_id)
    session = CaptureSession.objects.get(id=session_id)
    
    # Get intent from session
    intent_code = session.intent  # e.g., 'supplier_invoice'
    intent = DocumentIntent.objects.get(code=intent_code, company=session.company)
    
    # Run OCR
    extraction_result = extract_with_intent(
        document_key=document.storage_key,
        intent=intent
    )
    
    # Save extraction
    extraction = DocumentExtraction.objects.create(
        document=document,
        session=session,
        document_type=intent_code,
        overall_confidence=extraction_result['overall_confidence'],
        structured_json=extraction_result,
    )
    
    # Build GENERIC prefill payload
    prefill = build_prefill_from_extraction(
        extraction=extraction,
        intent=intent,
        company=session.company
    )
    
    session.status = 'extracted'
    session.result_payload = prefill  # Generic prefill
    session.save()


def build_prefill_from_extraction(extraction, intent, company):
    """Convert extraction → generic prefill for any form."""
    
    extracted_fields = extraction.structured_json['fields']
    form_mapping = intent.form_field_mapping
    
    prefill = {}
    for form_field, extraction_field_key in form_mapping.items():
        if extraction_field_key in extracted_fields:
            prefill[form_field] = {
                'value': extracted_fields[extraction_field_key]['value'],
                'confidence': extracted_fields[extraction_field_key]['confidence'],
                'evidence': extracted_fields[extraction_field_key]['evidence'],
            }
    
    return prefill
```

**Web form consumes generic prefill**:

```javascript
// Generic prefill handler
function applyExtractionPrefill(extractionResult, formName) {
  const prefill = extractionResult.prefill;
  
  // Get form-specific field mapping
  const fieldMap = getFieldMapping(formName);
  
  Object.entries(prefill).forEach(([field, data]) => {
    const element = document.querySelector(`[name="${field}"]`);
    if (element) {
      // Auto-fill high-confidence fields
      if (data.confidence >= 0.85) {
        element.value = data.value;
        element.classList.add('auto-filled');
      } else {
        // Show suggestion for medium-confidence
        showSuggestion(element, data.value, data.confidence);
      }
      
      // Show evidence badge
      addEvidenceBadge(element, data);
    }
  });
}
```

**New forms just define their mapping**:

```python
# forms/travel_expense.py
EXTRACTION_MAPPING = {
    'document_intent': 'travel_claim',
    'field_mapping': {
        'trip_date': 'invoice_date',
        'vendor_name': 'supplier_name',
        'amount': 'total_amount',
        'receipt_no': 'invoice_no',
    }
}
```

---

## CRITICAL FIX: Flutter Dependencies + Codegen

### Current Problem

pubspec.yaml lists `build_runner` but code imports `freezed_annotation` which isn't listed. Code also uses `package:crypto/crypto.dart` without importing it.

### The Fix

**Updated pubspec.yaml**:

```yaml
dependencies:
  flutter:
    sdk: flutter

  # ... existing ...
  
  # Codegen + Type Safety
  freezed_annotation: ^2.4.0
  crypto: ^3.0.3
  
  # Riverpod
  riverpod: ^2.4.0
  riverpod_generator: ^2.3.0
  flutter_riverpod: ^2.4.0
  
  # API Client
  retrofit: ^4.1.0

dev_dependencies:
  flutter_test:
    sdk: flutter

  # Code generation
  build_runner: ^2.4.0
  freezed: ^2.4.0
  retrofit_generator: ^8.1.0
  riverpod_generator: ^2.3.0

  # Testing
  mockito: ^5.4.0
```

**Generate code**:

```bash
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

---

## CRITICAL FIX: File Checksumming for Large Files

### Current Problem

```dart
Future<String> computeChecksum(List<File> files) async {
  final bytes = <int>[];
  for (final file in files) {
    bytes.addAll(await file.readAsBytes());  // ❌ Loads full file into RAM
  }
  return sha256.convert(bytes).toString();
}
```

This fails for 20+ MB files on low-RAM devices.

### The Fix

**Stream-based hashing**:

```dart
import 'dart:io';
import 'package:crypto/crypto.dart';

Future<String> computeChecksumStream(List<File> files) async {
  final sink = AccumulatorSink<Digest>();
  final input = sha256.startChunkedConversion(sink);
  
  for (final file in files) {
    final stream = file.openRead();
    await stream.forEach((chunk) {
      input.add(chunk);
    });
  }
  
  input.close();
  final digest = sink.events.single;
  return digest.toString();
}
```

---

## SECURITY HARDENING: Audit Everything

### Rules

1. **One-time token = claim only**
   - After claim, don't reuse token for upload
   - Claim generates normal JWT context instead

2. **Rate-limit claim**
   - Max 5 failed claim attempts per user/device/hour
   - Lock device after 5 fails (require password reset)

3. **Device binding enforced everywhere**
   - Not just during claim; every API request checks device
   - If user logs in from new device, old refresh tokens invalid

4. **Encrypt offline queue**
   - Images stored locally must be encrypted (e.g., encrypted SQLite)

5. **Immutable audit log**
   - Every action: session created, claimed, uploaded, extracted, draft generated, human edited, approved
   - Deleted = marked as deleted, never purged

```python
# Backend rate limiting
from django_ratelimit.decorators import ratelimit

@ratelimit(key='user', rate='5/h', method='POST', block=True)
@action(detail=True, methods=['post'])
def claim(self, request, pk=None):
    # ... claim logic
    pass
```

---

## SUMMARY OF CHANGES

| Issue | Fix | Priority |
|-------|-----|----------|
| Routes don't match spec | Use standard DRF CRUD, @action only for non-CRUD | **P0** |
| Token in query string | Custom URI scheme (twisterp://), never HTTPS query | **P0** |
| Encoding mismatch | Standardize on base64url end-to-end | **P0** |
| No JV draft object | Add explicit JournalVoucherDraft model + lines | **P1** |
| Evidence not stored | Capture bbox + matched_text for every field | **P1** |
| Platform not generic | Add DocumentIntent + form-agnostic extraction | **P1** |
| Dependencies broken | Add missing packages to pubspec | **P0** |
| File checksumming | Stream-based hashing for large files | **P1** |
| Rate limiting missing | Enforce limits on claim + upload | **P1** |

---

## NEXT STEPS

1. **Update spec** with these fixes
2. **Regenerate code** files (backend routes, mobile pubspec)
3. **Re-test** authentication + capture session flow
4. **Security audit** before Week 1 starts

---

**This feedback turns a "demo that works" into "production-ready enterprise software."**

Apply these fixes. They matter.
