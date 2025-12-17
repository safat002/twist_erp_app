import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_models.dart';
import '../storage/secure_store.dart';
import '../services/settings_service.dart';
import '../config/environment.dart';

/// Provider for the Dio HTTP client instance
final dioProvider = Provider<Dio>((ref) {
  final settings = ref.watch(settingsProvider);
  final store = ref.read(secureStoreProvider);

  // Determine base URL: user settings > environment default
  String baseUrl = settings.normalizedApiBaseUrl;
  if (baseUrl.isEmpty) {
    baseUrl = appConfig.defaultApiBaseUrl;
  }

  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  // Log the base URL being used
  if (appConfig.enableLogging) {
    // ignore: avoid_print
    print('API Client initialized with baseUrl: $baseUrl');
  }

  // Request interceptor for auth token and API key
  dio.interceptors.add(QueuedInterceptorsWrapper(
    onRequest: (options, handler) async {
      // Log request details
      if (appConfig.enableLogging) {
        // ignore: avoid_print
        print('API Request: ${options.method} ${options.baseUrl}${options.path}');
      }

      // Add Bearer token if available
      final token = await store.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }

      // Add API key if configured
      if (settings.apiKey.isNotEmpty) {
        options.headers['X-API-Key'] = settings.apiKey;
      }

      handler.next(options);
    },
    onResponse: (response, handler) {
      if (appConfig.enableLogging) {
        // ignore: avoid_print
        print('API Response: ${response.statusCode} ${response.requestOptions.path}');
      }
      handler.next(response);
    },
    onError: (error, handler) async {
      // Log errors for debugging
      if (appConfig.enableLogging) {
        // ignore: avoid_print
        print('API Error: ${error.message}');
        // ignore: avoid_print
        print('Request: ${error.requestOptions.baseUrl}${error.requestOptions.path}');
        // ignore: avoid_print
        print('Status: ${error.response?.statusCode}');
      }
      handler.next(error);
    },
  ));

  return dio;
});

/// Provider for the API client
final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = ref.watch(dioProvider);
  return ApiClient(dio);
});

/// API client for Twist ERP backend
class ApiClient {
  ApiClient(this._dio);
  final Dio _dio;

  /// Update the base URL dynamically
  void updateBaseUrl(String newBaseUrl) {
    _dio.options.baseUrl = newBaseUrl;
  }

  /// Test the API connection
  Future<bool> testConnection() async {
    try {
      final response = await _dio.get(
        '/api/v1/health',
        options: Options(
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Login with username and password (SimpleJWT)
  Future<LoginResponse> login({
    required String username,
    required String password,
    required String deviceName,
    required String platform,
  }) async {
    final response = await _dio.post(
      '/api/v1/auth/token/',
      data: {
        'username': username,
        'password': password,
      },
    );
    return LoginResponse.fromSimpleJwt(
      response.data as Map<String, dynamic>,
      username: username,
      deviceName: deviceName,
    );
  }

  /// Refresh authentication token (SimpleJWT)
  Future<LoginResponse> refreshToken({required String refreshToken}) async {
    final response = await _dio.post(
      '/api/v1/auth/token/refresh/',
      data: {'refresh': refreshToken},
    );
    return LoginResponse.fromRefresh(response.data as Map<String, dynamic>);
  }

  /// Logout - SimpleJWT doesn't have a logout endpoint, just clear local tokens
  Future<void> logout() async {
    // SimpleJWT tokens are stateless, just clear locally
    // No server-side logout needed
  }

  /// Claim a capture session
  Future<CaptureSessionStatus> claimSession({
    required String sessionId,
    required String token,
    required String deviceId,
  }) async {
    final response = await _dio.post(
      '/api/v1/capture-sessions/$sessionId/claim',
      data: {
        'one_time_token': token,
        'device_id': deviceId,
      },
    );
    return CaptureSessionStatus.fromJson(response.data as Map<String, dynamic>);
  }

  /// Upload captured documents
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
      '/api/v1/capture-sessions/$sessionId/upload',
      data: form,
      options: Options(contentType: 'multipart/form-data'),
    );
    return UploadResponse.fromJson(response.data as Map<String, dynamic>);
  }

  /// Get session status
  Future<CaptureSessionStatus> getSessionStatus(String sessionId) async {
    final response = await _dio.get('/api/v1/capture-sessions/$sessionId');
    return CaptureSessionStatus.fromJson(response.data as Map<String, dynamic>);
  }
}
