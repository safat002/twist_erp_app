import 'dart:io';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../models/auth_models.dart';
import '../storage/secure_store.dart';
import '../utils/checksum.dart';
import '../utils/error_handler.dart';
import 'logging_service.dart';

final captureControllerProvider =
    StateNotifierProvider<CaptureController, CaptureState>((ref) {
  return CaptureController(
    client: ref.read(apiClientProvider),
    store: ref.read(secureStoreProvider),
  );
});

class CaptureController extends StateNotifier<CaptureState> {
  CaptureController({required ApiClient client, required SecureStore store})
      : _client = client,
        _store = store,
        super(CaptureState.initial());

  final ApiClient _client;
  final SecureStore _store;

  /// Handle QR code detection
  void onQrDetected(BarcodeCapture capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;

    log.logAction('qr_scanned');

    // Expect QR payload like https://.../capture?session_id=...&token=...
    final uri = Uri.tryParse(code);
    if (uri == null) {
      log.warning('Invalid QR payload', data: {'raw': code});
      state = state.copyWith(error: 'Invalid QR code format');
      return;
    }

    final sessionId = uri.queryParameters['session_id'];
    final token = uri.queryParameters['token'];

    if (sessionId == null || token == null) {
      log.warning('QR missing parameters', data: {'params': uri.queryParameters});
      state = state.copyWith(error: 'QR code missing required parameters');
      return;
    }

    claimSession(sessionId, token);
  }

  /// Claim a capture session
  Future<void> claimSession(String sessionId, String token) async {
    state = state.copyWith(isLoading: true, error: null, sessionId: sessionId);
    log.logAction('claim_session', data: {'session_id': sessionId});

    try {
      final deviceId = await _store.readDeviceId() ?? '';
      final response = await _client.claimSession(
        sessionId: sessionId,
        token: token,
        deviceId: deviceId,
      );

      log.info('Session claimed', data: {'status': response.status});
      state = state.copyWith(status: response.status, isLoading: false);
    } on DioException catch (e) {
      final error = NetworkException.fromDioError(e);
      log.error('Claim session failed', error: e, data: {'code': error.code});

      String message;
      if (error.statusCode == 404) {
        message = 'Session not found or expired';
      } else if (error.statusCode == 409) {
        message = 'Session already claimed by another device';
      } else {
        message = error.message;
      }

      state = state.copyWith(isLoading: false, error: message);
    } catch (e, stackTrace) {
      log.error('Claim session unexpected error', error: e, stackTrace: stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getUserMessage(e),
      );
    }
  }

  /// Capture a document page
  Future<void> capture() async {
    log.logAction('capture_start');

    try {
      final pictures = await CunningDocumentScanner.getPictures();

      if (pictures == null || pictures.isEmpty) {
        log.info('Capture cancelled by user');
        return;
      }

      final newPages = <Uint8List>[];
      for (final picturePath in pictures) {
        final bytes = await File(picturePath).readAsBytes();
        newPages.add(bytes);
      }

      final updatedPages = [...state.pages, ...newPages];

      log.logAction('capture_success', data: {
        'page_count': updatedPages.length,
        'new_pages': newPages.length,
      });

      state = state.copyWith(
        pages: updatedPages,
        previewImage: updatedPages.last,
        status: 'captured',
        error: null,
      );
    } on Exception catch (e) {
      log.error('Camera/Scanner error', error: e);

      String message;
      if (e.toString().contains('permission')) {
        message = 'Camera permission denied. Please enable it in settings.';
      } else {
        message = 'Camera/Scanner unavailable. Please try again.';
      }

      state = state.copyWith(error: message);
    }
  }

  /// Remove the last captured page
  void removeLastPage() {
    if (state.pages.isEmpty) return;

    final updatedPages = List<Uint8List>.from(state.pages)..removeLast();
    log.logAction('remove_page', data: {'remaining': updatedPages.length});

    state = state.copyWith(
      pages: updatedPages,
      previewImage: updatedPages.isNotEmpty ? updatedPages.last : null,
    );
  }

  /// Upload captured documents
  Future<bool> upload() async {
    if (state.sessionId == null) {
      state = state.copyWith(error: 'No session claimed. Please scan a QR code first.');
      return false;
    }

    if (state.pages.isEmpty) {
      state = state.copyWith(error: 'Please capture at least one page.');
      return false;
    }

    state = state.copyWith(isLoading: true, error: null, status: 'uploading');
    log.logAction('upload_start', data: {
      'session_id': state.sessionId,
      'page_count': state.pages.length,
    });

    try {
      final files = <MultipartFile>[];
      for (var i = 0; i < state.pages.length; i++) {
        files.add(MultipartFile.fromBytes(
          state.pages[i],
          filename: 'page_${i + 1}.jpg',
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      final allBytes = Uint8List.fromList(state.pages.expand((p) => p).toList());
      final checksum = computeChecksum(allBytes);

      final response = await _client.uploadSession(
        sessionId: state.sessionId!,
        files: files,
        checksum: checksum,
      );

      log.logAction('upload_success', data: {
        'session_id': state.sessionId,
        'status': response.status,
      });

      state = state.copyWith(status: response.status, isLoading: false);
      return true;
    } on DioException catch (e) {
      final error = NetworkException.fromDioError(e);
      log.error('Upload failed', error: e, data: {
        'code': error.code,
        'session_id': state.sessionId,
      });

      String message;
      if (error.code == 'CONNECTION_ERROR' || error.code == 'CONNECTION_TIMEOUT') {
        message = 'Upload failed. Please check your connection and try again.';
      } else if (error.statusCode == 413) {
        message = 'Files too large. Please capture fewer pages.';
      } else {
        message = error.message;
      }

      state = state.copyWith(isLoading: false, error: message, status: 'captured');
      return false;
    } catch (e, stackTrace) {
      log.error('Upload unexpected error', error: e, stackTrace: stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getUserMessage(e),
        status: 'captured',
      );
      return false;
    }
  }

  /// Get current session status from server
  Future<void> refreshStatus() async {
    if (state.sessionId == null) return;

    try {
      final response = await _client.getSessionStatus(state.sessionId!);
      state = state.copyWith(
        status: response.status,
        result: response.result,
      );
    } catch (e) {
      log.warning('Failed to refresh status', data: {'error': e.toString()});
    }
  }

  /// Reset capture state for new session
  void resetCapture() {
    log.logAction('reset_capture');
    state = state.copyWith(
      previewImage: null,
      error: null,
      pages: [],
      status: state.sessionId != null ? 'claimed' : 'created',
    );
  }

  /// Completely reset state
  void reset() {
    log.logAction('full_reset');
    state = CaptureState.initial();
  }

  /// Clear error message
  void clearError() {
    state = state.copyWith(error: null);
  }
}

class CaptureState {
  const CaptureState({
    required this.isLoading,
    required this.sessionId,
    required this.status,
    required this.pages,
    required this.previewImage,
    required this.error,
    required this.result,
  });

  factory CaptureState.initial() => const CaptureState(
        isLoading: false,
        sessionId: null,
        status: 'created',
        pages: [],
        previewImage: null,
        error: null,
        result: null,
      );

  final bool isLoading;
  final String? sessionId;
  final String status;
  final List<Uint8List> pages;
  final Uint8List? previewImage;
  final String? error;
  final ExtractionResult? result;

  /// Check if session is ready for capture
  bool get canCapture => sessionId != null && status == 'claimed';

  /// Check if session has pages ready to upload
  bool get canUpload => sessionId != null && pages.isNotEmpty && !isLoading;

  /// Get status display text
  String get statusText {
    switch (status) {
      case 'created':
        return 'Scan QR Code';
      case 'claimed':
        return 'Ready to Capture';
      case 'captured':
        return '${pages.length} page(s) captured';
      case 'uploading':
        return 'Uploading...';
      case 'uploaded':
        return 'Processing...';
      case 'processing':
        return 'Extracting data...';
      case 'completed':
        return 'Complete';
      case 'failed':
        return 'Failed';
      default:
        return status;
    }
  }

  CaptureState copyWith({
    bool? isLoading,
    String? sessionId,
    String? status,
    List<Uint8List>? pages,
    Uint8List? previewImage,
    String? error,
    ExtractionResult? result,
  }) {
    return CaptureState(
      isLoading: isLoading ?? this.isLoading,
      sessionId: sessionId ?? this.sessionId,
      status: status ?? this.status,
      pages: pages ?? this.pages,
      previewImage: previewImage,
      error: error,
      result: result ?? this.result,
    );
  }
}
