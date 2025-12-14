import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_models.dart';
import '../storage/secure_store.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: const String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.example.com'),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  final store = ref.read(secureStoreProvider);
  dio.interceptors.add(QueuedInterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await store.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer ';
      }
      handler.next(options);
    },
  ));
  return ApiClient(dio);
});

class ApiClient {
  ApiClient(this._dio);
  final Dio _dio;

  Future<LoginResponse> login({
    required String username,
    required String password,
    required String deviceName,
    required String platform,
  }) async {
    final response = await _dio.post(
      '/api/v1/auth/login',
      data: {
        'username': username,
        'password': password,
        'device_name': deviceName,
        'platform': platform,
      },
    );
    return LoginResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<CaptureSessionStatus> claimSession({
    required String sessionId,
    required String token,
    required String deviceId,
  }) async {
    final response = await _dio.post(
      '/api/v1/capture-sessions//claim',
      data: {
        'one_time_token': token,
        'device_id': deviceId,
      },
    );
    return CaptureSessionStatus.fromJson(response.data as Map<String, dynamic>);
  }

  Future<UploadResponse> uploadSession({
    required String sessionId,
    required List<MultipartFile> files,
    required String checksum,
  }) async {
    final form = FormData.fromMap({
      'files': files,
      'checksum': checksum,
    });
    final response = await _dio.post(
      '/api/v1/capture-sessions//upload',
      data: form,
      options: Options(contentType: 'multipart/form-data'),
    );
    return UploadResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<CaptureSessionStatus> getSessionStatus(String sessionId) async {
    final response = await _dio.get('/api/v1/capture-sessions/');
    return CaptureSessionStatus.fromJson(response.data as Map<String, dynamic>);
  }
}
