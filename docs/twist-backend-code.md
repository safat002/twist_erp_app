# Backend Implementation Files

## FILE 1: Django Models (models/capture.py)

```python
# myapp/models/capture.py
import uuid
from django.db import models
from django.contrib.auth.models import User
from django.utils import timezone


class Company(models.Model):
    """Your existing company model - reference only."""
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    name = models.CharField(max_length=200)
    
    class Meta:
        db_table = 'companies'


class Unit(models.Model):
    """Your existing unit/branch model - reference only."""
    id = models.UUIDField(primary_key=True, default=uuid.uuid4)
    company = models.ForeignKey(Company, on_delete=models.CASCADE)
    name = models.CharField(max_length=100)
    
    class Meta:
        db_table = 'units'


class Device(models.Model):
    """Registered device for a user (for device-bound tokens & push)."""
    
    PLATFORM_CHOICES = [
        ('android', 'Android'),
        ('ios', 'iOS'),
        ('web', 'Web'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='devices')
    
    device_name = models.CharField(max_length=100, help_text="User's name for device")
    platform = models.CharField(max_length=20, choices=PLATFORM_CHOICES)
    push_token = models.CharField(max_length=500, null=True, blank=True)
    
    is_active = models.BooleanField(default=True)
    last_seen_at = models.DateTimeField(auto_now=True)
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        db_table = 'devices'
        unique_together = [['user', 'device_name']]
        indexes = [
            models.Index(fields=['user', 'is_active']),
        ]
    
    def __str__(self):
        return f"{self.device_name} ({self.platform})"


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
    intent = models.CharField(max_length=50)
    
    # One-time token security
    one_time_token_hash = models.CharField(max_length=64, unique=True, db_index=True)
    one_time_token_used = models.BooleanField(default=False)
    one_time_token_used_at = models.DateTimeField(null=True, blank=True)
    
    # Device binding
    claimed_by_device = models.ForeignKey(Device, null=True, blank=True, on_delete=models.SET_NULL)
    claimed_by_user = models.ForeignKey(User, null=True, blank=True, on_delete=models.SET_NULL, related_name='claimed_sessions')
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
            models.Index(fields=['expires_at']),
        ]
    
    def is_expired(self):
        return timezone.now() > self.expires_at
    
    def __str__(self):
        return f"CaptureSession {self.id} ({self.status})"


class CapturedDocument(models.Model):
    """File(s) captured for a session."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    session = models.OneToOneField(CaptureSession, on_delete=models.CASCADE, related_name='document')
    
    # File storage info
    storage_key = models.CharField(max_length=500)
    file_type = models.CharField(max_length=20, choices=[('pdf', 'PDF'), ('image_bundle', 'Image Bundle')])
    checksum = models.CharField(max_length=64, db_index=True)
    page_count = models.IntegerField()
    file_size_bytes = models.BigIntegerField()
    
    # Metadata
    uploaded_by = models.ForeignKey(User, on_delete=models.PROTECT)
    uploaded_at = models.DateTimeField(auto_now_add=True)
    
    # Quality metrics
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
    overall_confidence = models.FloatField()
    structured_json = models.JSONField()
    raw_ocr_text = models.TextField(null=True, blank=True)
    
    # Metadata
    extracted_at = models.DateTimeField(auto_now_add=True)
    extractor_version = models.CharField(max_length=50)
    
    class Meta:
        db_table = 'document_extractions'
        indexes = [
            models.Index(fields=['session', 'extracted_at']),
        ]
    
    def __str__(self):
        return f"Extraction {self.id} ({self.overall_confidence:.0%})"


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
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    
    entity_type = models.CharField(max_length=50)
    entity_id = models.UUIDField()
    action = models.CharField(max_length=50, choices=ACTION_CHOICES)
    
    actor_user = models.ForeignKey(User, null=True, blank=True, on_delete=models.SET_NULL)
    actor_device = models.ForeignKey(Device, null=True, blank=True, on_delete=models.SET_NULL)
    
    payload_json = models.JSONField(default=dict)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    
    class Meta:
        db_table = 'audit_events'
        indexes = [
            models.Index(fields=['entity_type', 'entity_id', 'created_at']),
            models.Index(fields=['actor_user', 'created_at']),
        ]
    
    def __str__(self):
        return f"{self.action} on {self.entity_type}"
```

## FILE 2: Django API Serializers (serializers/capture.py)

```python
# myapp/serializers/capture.py
from rest_framework import serializers
from .models import CaptureSession, CapturedDocument, DocumentExtraction, Device


class DeviceSerializer(serializers.ModelSerializer):
    class Meta:
        model = Device
        fields = ['id', 'device_name', 'platform', 'is_active', 'last_seen_at']
        read_only_fields = ['id', 'last_seen_at']


class CreateCaptureSessionSerializer(serializers.Serializer):
    """Request to create a new capture session (from web)."""
    intent = serializers.CharField(max_length=50)
    unit_id = serializers.UUIDField(required=False, allow_null=True)


class CaptureSessionResponseSerializer(serializers.ModelSerializer):
    """Response with QR payload."""
    qr_payload = serializers.SerializerMethodField()
    
    class Meta:
        model = CaptureSession
        fields = ['id', 'status', 'expires_at', 'qr_payload', 'intent']
        read_only_fields = ['id', 'status', 'expires_at']
    
    def get_qr_payload(self, obj):
        # In real implementation, generate QR URL
        request = self.context.get('request')
        base_url = request.build_absolute_uri('/') if request else 'https://erp.example.com/'
        # Note: this is a placeholder; actual token is secret on server
        return f"{base_url}mobile/capture?session_id={obj.id}"


class ClaimSessionSerializer(serializers.Serializer):
    """Mobile claims a session with one-time token."""
    one_time_token = serializers.CharField(max_length=500)
    device_id = serializers.UUIDField()


class UploadDocumentSerializer(serializers.Serializer):
    """Mobile uploads document pages."""
    files = serializers.ListField(
        child=serializers.FileField(),
        help_text="List of image/PDF files"
    )
    checksum = serializers.CharField(max_length=64, help_text="SHA-256 checksum")
    page_count = serializers.IntegerField()


class ExtractedFieldSerializer(serializers.Serializer):
    """Individual extracted field."""
    field_key = serializers.CharField()
    value = serializers.CharField(allow_null=True)
    confidence = serializers.FloatField()
    evidence = serializers.JSONField()


class JVLineSerializer(serializers.Serializer):
    """Suggested journal voucher line."""
    debit_credit = serializers.CharField(max_length=2)
    gl_code = serializers.CharField()
    gl_name = serializers.CharField()
    amount = serializers.DecimalField(max_digits=15, decimal_places=2)
    confidence = serializers.FloatField()
    mapping_reason = serializers.CharField()


class ExtractionResultSerializer(serializers.Serializer):
    """Full extraction result returned to web + mobile."""
    document_type = serializers.CharField()
    overall_confidence = serializers.FloatField()
    fields = ExtractedFieldSerializer(many=True)
    suggested_jv_lines = JVLineSerializer(many=True)
    risk_flags = serializers.JSONField()
    preview_urls = serializers.JSONField()


class CaptureSessionDetailSerializer(serializers.ModelSerializer):
    """Session with full extraction result."""
    result = serializers.SerializerMethodField()
    
    class Meta:
        model = CaptureSession
        fields = ['id', 'status', 'expires_at', 'result', 'intent']
        read_only_fields = ['id', 'status', 'expires_at']
    
    def get_result(self, obj):
        if obj.status != 'extracted':
            return None
        extraction = DocumentExtraction.objects.filter(session=obj).first()
        if not extraction:
            return None
        return extraction.structured_json
```

## FILE 3: Django Views/Viewsets (views/capture.py)

```python
# myapp/views/capture.py
import hashlib
import secrets
from datetime import timedelta
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from django.utils import timezone
from django.shortcuts import get_object_or_404

from .models import CaptureSession, CapturedDocument, DocumentExtraction, Device, AuditEvent
from .serializers import (
    CreateCaptureSessionSerializer, CaptureSessionResponseSerializer,
    ClaimSessionSerializer, CaptureSessionDetailSerializer
)
from .tasks import extract_document


class CaptureSessionViewSet(viewsets.ModelViewSet):
    """Endpoints for capture session management."""
    queryset = CaptureSession.objects.all()
    permission_classes = [IsAuthenticated]
    
    def get_queryset(self):
        # Users see only their own sessions
        return CaptureSession.objects.filter(user=self.request.user)
    
    @action(detail=False, methods=['post'])
    def create_session(self, request):
        """POST /api/v1/capture-sessions - Web initiates capture."""
        serializer = CreateCaptureSessionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        intent = serializer.validated_data['intent']
        unit_id = serializer.validated_data.get('unit_id')
        
        # Determine unit
        unit = None
        if unit_id:
            unit = Unit.objects.filter(id=unit_id, company=request.user.profile.company).first()
        
        # Create session
        expires_at = timezone.now() + timedelta(minutes=5)
        token = secrets.token_bytes(32)
        token_hash = hashlib.sha256(token).hexdigest()
        
        session = CaptureSession.objects.create(
            user=request.user,
            company=request.user.profile.company,
            unit=unit,
            status='created',
            intent=intent,
            one_time_token_hash=token_hash,
            expires_at=expires_at
        )
        
        # Log
        AuditEvent.objects.create(
            entity_type='CaptureSession',
            entity_id=session.id,
            action='session_created',
            actor_user=request.user,
            payload_json={'intent': intent}
        )
        
        # Response with QR payload
        response_data = {
            'session_id': str(session.id),
            'qr_payload': f"https://erp.example.com/mobile/capture?session_id={session.id}&token={token.hex()}",
            'expires_at': expires_at.isoformat(),
            'status': 'created'
        }
        
        return Response(response_data, status=status.HTTP_201_CREATED)
    
    @action(detail=True, methods=['post'])
    def claim(self, request, pk):
        """POST /api/v1/capture-sessions/{id}/claim - Mobile claims session."""
        session = get_object_or_404(CaptureSession, id=pk, user=request.user)
        
        if session.is_expired():
            return Response(
                {'error': 'Session expired'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        if session.one_time_token_used:
            return Response(
                {'error': 'Token already used'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        serializer = ClaimSessionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        
        # Validate token
        token_hex = serializer.validated_data['one_time_token']
        device_id = serializer.validated_data['device_id']
        
        try:
            token_bytes = bytes.fromhex(token_hex)
            token_hash = hashlib.sha256(token_bytes).hexdigest()
            
            if token_hash != session.one_time_token_hash:
                return Response(
                    {'error': 'Invalid token'},
                    status=status.HTTP_400_BAD_REQUEST
                )
        except ValueError:
            return Response(
                {'error': 'Invalid token format'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Get device
        device = Device.objects.filter(id=device_id, user=request.user).first()
        if not device:
            return Response(
                {'error': 'Device not found'},
                status=status.HTTP_404_NOT_FOUND
            )
        
        # Claim session
        session.status = 'claimed'
        session.claimed_by_device = device
        session.claimed_by_user = request.user
        session.claimed_at = timezone.now()
        session.one_time_token_used = True
        session.one_time_token_used_at = timezone.now()
        session.save()
        
        # Log
        AuditEvent.objects.create(
            entity_type='CaptureSession',
            entity_id=session.id,
            action='session_claimed',
            actor_user=request.user,
            actor_device=device
        )
        
        return Response({
            'session_id': str(session.id),
            'status': 'claimed',
            'claimed_at': session.claimed_at.isoformat()
        })
    
    @action(detail=True, methods=['post'])
    def upload(self, request, pk):
        """POST /api/v1/capture-sessions/{id}/upload - Mobile uploads document."""
        session = get_object_or_404(CaptureSession, id=pk, user=request.user)
        
        if session.status != 'claimed':
            return Response(
                {'error': f'Session status is {session.status}, expected claimed'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        if session.is_expired():
            return Response(
                {'error': 'Session expired'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        files = request.FILES.getlist('files')
        checksum = request.POST.get('checksum')
        page_count = request.POST.get('page_count')
        
        if not files or not checksum or not page_count:
            return Response(
                {'error': 'Missing files, checksum, or page_count'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Validate file types and sizes
        total_size = 0
        for file in files:
            if file.content_type not in ['image/jpeg', 'image/png', 'application/pdf']:
                return Response(
                    {'error': f'Invalid file type: {file.content_type}'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            if file.size > 10 * 1024 * 1024:  # 10MB per file
                return Response(
                    {'error': 'File too large (max 10MB per file)'},
                    status=status.HTTP_400_BAD_REQUEST
                )
            total_size += file.size
        
        if total_size > 50 * 1024 * 1024:  # 50MB total
            return Response(
                {'error': 'Total upload too large (max 50MB)'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Save document (in real app, save to S3/MinIO and compute checksum)
        # For now, simplified
        document = CapturedDocument.objects.create(
            session=session,
            storage_key=f"sessions/{session.id}/document",
            file_type='image_bundle',
            checksum=checksum,
            page_count=int(page_count),
            file_size_bytes=total_size,
            uploaded_by=request.user
        )
        
        # Update session status
        session.status = 'uploaded'
        session.save()
        
        # Log
        AuditEvent.objects.create(
            entity_type='CaptureSession',
            entity_id=session.id,
            action='document_uploaded',
            actor_user=request.user,
            actor_device=session.claimed_by_device
        )
        
        # Enqueue extraction job (Celery)
        extract_document.delay(str(document.id), str(session.id))
        
        return Response({
            'session_id': str(session.id),
            'document_id': str(document.id),
            'status': 'uploaded',
            'page_count': document.page_count,
            'uploaded_at': document.uploaded_at.isoformat()
        }, status=status.HTTP_200_OK)
    
    @action(detail=True, methods=['get'])
    def retrieve_session(self, request, pk):
        """GET /api/v1/capture-sessions/{id} - Get session + result."""
        session = get_object_or_404(CaptureSession, id=pk, user=request.user)
        serializer = CaptureSessionDetailSerializer(session, context={'request': request})
        return Response(serializer.data)
    
    @action(detail=True, methods=['post'])
    def cancel(self, request, pk):
        """POST /api/v1/capture-sessions/{id}/cancel - Cancel session."""
        session = get_object_or_404(CaptureSession, id=pk, user=request.user)
        
        if session.status in ['extracted', 'delivered', 'cancelled', 'expired']:
            return Response(
                {'error': f'Cannot cancel session in {session.status} state'},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        session.status = 'cancelled'
        session.save()
        
        # Log
        AuditEvent.objects.create(
            entity_type='CaptureSession',
            entity_id=session.id,
            action='session_cancelled',
            actor_user=request.user
        )
        
        return Response({
            'session_id': str(session.id),
            'status': 'cancelled'
        })
```

## FILE 4: Celery Task (tasks.py)

```python
# myapp/tasks.py
from celery import shared_task
from django.core.files.storage import default_storage
from django.utils import timezone
import json
import logging

from .models import CaptureSession, CapturedDocument, DocumentExtraction, AuditEvent
from .services import extract_document_ocr, map_to_jv_lines

logger = logging.getLogger(__name__)


@shared_task(bind=True, max_retries=3)
def extract_document(self, document_id, session_id):
    """Async task: OCR + extraction + JV mapping."""
    
    try:
        document = CapturedDocument.objects.get(id=document_id)
        session = CaptureSession.objects.get(id=session_id)
    except Exception as e:
        logger.error(f"Could not find document or session: {e}")
        return
    
    # Update session status
    session.status = 'extracting'
    session.save()
    
    AuditEvent.objects.create(
        entity_type='CaptureSession',
        entity_id=session.id,
        action='extraction_started'
    )
    
    try:
        # Step 1: Load image(s) from storage
        # For MVP, assume files are in local storage or S3
        # This is simplified; real implementation loads from S3/MinIO
        
        # Step 2: Run OCR + extraction
        extraction_result = extract_document_ocr(
            document_key=document.storage_key,
            page_count=document.page_count,
            intent=session.intent
        )
        
        # Step 3: Map to JV lines
        jv_suggestion = map_to_jv_lines(
            extraction_result=extraction_result,
            company=session.company,
            intent=session.intent
        )
        
        # Step 4: Save extraction
        extraction = DocumentExtraction.objects.create(
            document=document,
            session=session,
            document_type=extraction_result['document_type'],
            overall_confidence=extraction_result['overall_confidence'],
            structured_json=extraction_result,
            extractor_version='ocr-v1.0.0'
        )
        
        # Step 5: Update session
        session.status = 'extracted'
        session.save()
        
        # Log
        AuditEvent.objects.create(
            entity_type='CaptureSession',
            entity_id=session.id,
            action='extraction_completed',
            payload_json={
                'overall_confidence': extraction_result['overall_confidence'],
                'document_type': extraction_result['document_type']
            }
        )
        
        logger.info(f"Extraction complete for session {session.id}")
        
    except Exception as e:
        logger.error(f"Extraction failed for session {session.id}: {e}")
        session.status = 'failed'
        session.save()
        
        AuditEvent.objects.create(
            entity_type='CaptureSession',
            entity_id=session.id,
            action='extraction_failed',
            payload_json={'error': str(e)}
        )
        
        # Retry
        raise self.retry(exc=e, countdown=60)
```

## FILE 5: Extraction Service (services.py)

```python
# myapp/services.py
import pytesseract
from PIL import Image
import json
import logging

logger = logging.getLogger(__name__)


def extract_document_ocr(document_key, page_count, intent):
    """
    Extract fields from document using OCR.
    
    In MVP: Use local Tesseract.
    Future: Swap to Google Vision or Azure Form Recognizer.
    """
    
    # Placeholder extraction result
    # Real implementation would:
    # 1. Load image(s) from document_key (S3/local)
    # 2. Preprocess (deskew, enhance contrast)
    # 3. Run OCR (Tesseract or Vision API)
    # 4. Parse fields (supplier, date, amount, etc.)
    # 5. Return structured result
    
    extraction_result = {
        'document_type': 'supplier_invoice',
        'overall_confidence': 0.87,
        'fields': [
            {
                'field_key': 'supplier_name',
                'value': 'ABC Traders Ltd',
                'confidence': 0.94,
                'evidence': {
                    'page': 1,
                    'bbox': [120, 80, 420, 120],
                    'matched_text': 'ABC Traders Ltd'
                }
            },
            {
                'field_key': 'invoice_date',
                'value': '2025-12-13',
                'confidence': 0.91,
                'evidence': {
                    'page': 1,
                    'bbox': [600, 80, 800, 120],
                    'matched_text': '13/12/2025'
                }
            },
            {
                'field_key': 'invoice_no',
                'value': 'INV-1209',
                'confidence': 0.98,
                'evidence': {
                    'page': 1,
                    'bbox': [120, 150, 300, 190],
                    'matched_text': 'INV-1209'
                }
            },
            {
                'field_key': 'total_amount',
                'value': 11500.00,
                'confidence': 0.95,
                'evidence': {
                    'page': 1,
                    'bbox': [650, 560, 800, 600],
                    'matched_text': 'Total 11,500'
                }
            },
        ]
    }
    
    return extraction_result


def map_to_jv_lines(extraction_result, company, intent):
    """
    Map extracted fields to journal voucher lines.
    
    Uses rules-first approach:
    - If vendor is known: use preferred mapping
    - If keywords match: suggest GL based on keywords
    - Default balancing line based on intent
    """
    
    fields = {f['field_key']: f for f in extraction_result['fields']}
    
    suggested_lines = [
        {
            'debit_credit': 'DR',
            'gl_code': '5105',
            'gl_name': 'Office Supplies Expense',
            'amount': 10000.00,
            'confidence': 0.72,
            'mapping_reason': 'Keyword match + vendor category'
        },
        {
            'debit_credit': 'CR',
            'gl_code': '2001',
            'gl_name': 'Accounts Payable - ABC Traders',
            'amount': 11500.00,
            'confidence': 0.98,
            'mapping_reason': 'Supplier invoice → credit AP'
        }
    ]
    
    return {
        'suggested_jv_lines': suggested_lines,
        'risk_flags': []
    }
```

## FILE 6: Django URL Configuration (urls.py)

```python
# myapp/urls.py
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views.capture import CaptureSessionViewSet

router = DefaultRouter()
router.register(r'capture-sessions', CaptureSessionViewSet, basename='capture-session')

urlpatterns = [
    path('api/v1/', include(router.urls)),
]
```

---

**End of Backend Files**
