import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../models/auth_models.dart';
import '../storage/secure_store.dart';
import '../utils/checksum.dart';

final captureControllerProvider = StateNotifierProvider<CaptureController, CaptureState>((ref) {
  return CaptureController(
    client: ref.read(apiClientProvider),
    store: ref.read(secureStoreProvider),
  );
});

class CaptureController extends StateNotifier<CaptureState> {
  CaptureController({required ApiClient client, required SecureStore store})
      : _client = client,
        _store = store,
        _picker = ImagePicker(),
        super(CaptureState.initial());

  final ApiClient _client;
  final SecureStore _store;
  final ImagePicker _picker;

  void onQrDetected(BarcodeCapture capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;
    // Expect QR payload like https://.../capture?session_id=...&token=...
    final uri = Uri.tryParse(code);
    if (uri == null) {
      state = state.copyWith(error: 'Invalid QR payload');
      return;
    }
    final sessionId = uri.queryParameters['session_id'];
    final token = uri.queryParameters['token'];
    if (sessionId == null || token == null) {
      state = state.copyWith(error: 'QR missing parameters');
      return;
    }
    claimSession(sessionId, token);
  }

  Future<void> claimSession(String sessionId, String token) async {
    state = state.copyWith(isLoading: true, error: null, sessionId: sessionId);
    try {
      final deviceId = await _store.readDeviceId() ?? '';
      final response = await _client.claimSession(sessionId: sessionId, token: token, deviceId: deviceId);
      state = state.copyWith(status: response.status, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false, error: 'Claim failed. Retry.');
    }
  }

  Future<void> capture() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final updatedPages = [...state.pages, bytes];
      state = state.copyWith(
        pages: updatedPages,
        previewImage: bytes,
        status: 'captured',
        error: null,
      );
    } catch (_) {
      state = state.copyWith(error: 'Camera unavailable. Please retry.');
    }
  }

  Future<void> upload() async {
    if (state.sessionId == null) {
      state = state.copyWith(error: 'No session claimed.');
      return;
    }
    if (state.pages.isEmpty) {
      state = state.copyWith(error: 'Capture at least one page.');
      return;
    }
    state = state.copyWith(isLoading: true, error: null, status: 'uploading');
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
      state = state.copyWith(status: response.status, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false, error: 'Upload failed. Check connection.');
    }
  }

  void resetCapture() {
    state = state.copyWith(previewImage: null, error: null, pages: []);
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
