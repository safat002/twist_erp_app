# Flutter Mobile App Implementation Files

## FILE 1: pubspec.yaml (Dependencies)

```yaml
name: twist_mobile
description: Twist ERP Mobile App - Camera Capture to Journal Voucher
publish_to: 'none'

version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter

  # Core Framework
  riverpod: ^2.4.0
  riverpod_generator: ^2.3.0
  flutter_riverpod: ^2.4.0

  # Routing
  go_router: ^12.0.0

  # Networking
  dio: ^5.3.0
  retrofit: ^4.1.0
  retrofit_generator: ^8.1.0

  # Authentication & Storage
  flutter_secure_storage: ^9.0.0
  jwt_decoder: ^2.0.1

  # Camera & Document
  camera: ^0.10.5+5
  image_picker: ^1.0.5
  image: ^4.1.0
  mobile_scanner: ^3.5.0

  # Real-time
  web_socket_channel: ^2.4.0

  # UI & State
  google_fonts: ^6.1.0
  cached_network_image: ^3.3.0

  # Utilities
  uuid: ^4.0.0
  intl: ^0.19.0
  logger: ^2.0.0
  path_provider: ^2.1.0
  sqflite: ^2.3.0

  # Error Tracking (optional)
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

flutter:
  uses-material-design: true
  assets:
    - assets/images/
  fonts:
    - family: GoogleSans
      fonts:
        - asset: assets/fonts/GoogleSans-Regular.ttf
```

## FILE 2: Models (lib/models/capture.dart)

```dart
// lib/models/capture.dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'capture.freezed.dart';
part 'capture.g.dart';

@freezed
class CaptureSession with _$CaptureSession {
  const factory CaptureSession({
    required String sessionId,
    required String status,
    required DateTime expiresAt,
    required String qrPayload,
    required String intent,
  }) = _CaptureSession;

  factory CaptureSession.fromJson(Map<String, dynamic> json) =>
      _$CaptureSessionFromJson(json);
}

@freezed
class ClaimSessionRequest with _$ClaimSessionRequest {
  const factory ClaimSessionRequest({
    required String oneTimeToken,
    required String deviceId,
  }) = _ClaimSessionRequest;

  factory ClaimSessionRequest.fromJson(Map<String, dynamic> json) =>
      _$ClaimSessionRequestFromJson(json);
}

@freezed
class ExtractionResult with _$ExtractionResult {
  const factory ExtractionResult({
    required String documentType,
    required double overallConfidence,
    required List<ExtractedField> fields,
    required List<JVLine> suggestedJVLines,
    required List<RiskFlag> riskFlags,
    required Map<String, String> previewUrls,
  }) = _ExtractionResult;

  factory ExtractionResult.fromJson(Map<String, dynamic> json) =>
      _$ExtractionResultFromJson(json);
}

@freezed
class ExtractedField with _$ExtractedField {
  const factory ExtractedField({
    required String fieldKey,
    required dynamic value,
    required double confidence,
    required FieldEvidence evidence,
  }) = _ExtractedField;

  factory ExtractedField.fromJson(Map<String, dynamic> json) =>
      _$ExtractedFieldFromJson(json);
}

@freezed
class FieldEvidence with _$FieldEvidence {
  const factory FieldEvidence({
    required int page,
    required List<int> bbox,
    required String matchedText,
  }) = _FieldEvidence;

  factory FieldEvidence.fromJson(Map<String, dynamic> json) =>
      _$FieldEvidenceFromJson(json);
}

@freezed
class JVLine with _$JVLine {
  const factory JVLine({
    required String debitCredit,
    required String glCode,
    required String glName,
    required double amount,
    required double confidence,
    required String mappingReason,
  }) = _JVLine;

  factory JVLine.fromJson(Map<String, dynamic> json) =>
      _$JVLineFromJson(json);
}

@freezed
class RiskFlag with _$RiskFlag {
  const factory RiskFlag({
    required String flag,
    String? fieldKey,
    double? confidence,
    required String message,
  }) = _RiskFlag;

  factory RiskFlag.fromJson(Map<String, dynamic> json) =>
      _$RiskFlagFromJson(json);
}

// Device model
@freezed
class Device with _$Device {
  const factory Device({
    required String id,
    required String deviceName,
    required String platform,
    required bool isActive,
  }) = _Device;

  factory Device.fromJson(Map<String, dynamic> json) =>
      _$DeviceFromJson(json);
}
```

## FILE 3: API Client (lib/services/api_client.dart)

```dart
// lib/services/api_client.dart
import 'package:retrofit/retrofit.dart';
import 'package:dio/dio.dart';
import '../models/capture.dart';

part 'api_client.g.dart';

@RestApi()
abstract class ApiClient {
  factory ApiClient(Dio dio, {String baseUrl}) = _ApiClient;

  // Auth Endpoints
  @POST('/api/v1/auth/login')
  Future<LoginResponse> login(@Body() LoginRequest request);

  @POST('/api/v1/auth/refresh')
  Future<RefreshTokenResponse> refreshToken(@Body() RefreshTokenRequest request);

  @POST('/api/v1/auth/logout')
  Future<void> logout(@Body() LogoutRequest request);

  // Capture Session Endpoints
  @POST('/api/v1/capture-sessions')
  Future<CaptureSessionResponse> createSession(
    @Body() CreateSessionRequest request,
  );

  @POST('/api/v1/capture-sessions/{sessionId}/claim')
  Future<ClaimResponse> claimSession(
    @Path() String sessionId,
    @Body() ClaimSessionRequest request,
  );

  @Multipart()
  @POST('/api/v1/capture-sessions/{sessionId}/upload')
  Future<UploadResponse> uploadDocument(
    @Path() String sessionId,
    @Part(name: 'files') List<MultipartFile> files,
    @Part(name: 'checksum') String checksum,
    @Part(name: 'page_count') int pageCount,
  );

  @GET('/api/v1/capture-sessions/{sessionId}')
  Future<SessionDetailResponse> getSession(
    @Path() String sessionId,
  );

  @POST('/api/v1/capture-sessions/{sessionId}/cancel')
  Future<CancelResponse> cancelSession(
    @Path() String sessionId,
  );
}

class LoginRequest {
  final String username;
  final String password;
  final String deviceName;
  final String platform;

  LoginRequest({
    required this.username,
    required this.password,
    required this.deviceName,
    required this.platform,
  });

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
    'device_name': deviceName,
    'platform': platform,
  };
}

class LoginResponse {
  final User user;
  final String accessToken;
  final String refreshToken;
  final String deviceId;
  final int expiresIn;

  LoginResponse({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    required this.deviceId,
    required this.expiresIn,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) => LoginResponse(
    user: User.fromJson(json['user']),
    accessToken: json['access_token'],
    refreshToken: json['refresh_token'],
    deviceId: json['device_id'],
    expiresIn: json['expires_in'],
  );
}

class User {
  final String id;
  final String username;
  final String email;
  final String fullName;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    username: json['username'],
    email: json['email'],
    fullName: json['full_name'],
  );
}

// Additional request/response classes...
class RefreshTokenRequest {
  final String refreshToken;
  RefreshTokenRequest({required this.refreshToken});
  Map<String, dynamic> toJson() => {'refresh_token': refreshToken};
}

class RefreshTokenResponse {
  final String accessToken;
  final int expiresIn;
  RefreshTokenResponse({required this.accessToken, required this.expiresIn});
  factory RefreshTokenResponse.fromJson(Map<String, dynamic> json) =>
    RefreshTokenResponse(
      accessToken: json['access_token'],
      expiresIn: json['expires_in'],
    );
}

class LogoutRequest {
  final String deviceId;
  LogoutRequest({required this.deviceId});
  Map<String, dynamic> toJson() => {'device_id': deviceId};
}

class CreateSessionRequest {
  final String intent;
  final String? unitId;
  CreateSessionRequest({required this.intent, this.unitId});
  Map<String, dynamic> toJson() => {
    'intent': intent,
    if (unitId != null) 'unit_id': unitId,
  };
}

class CaptureSessionResponse {
  final String sessionId;
  final String qrPayload;
  final DateTime expiresAt;
  final String status;

  CaptureSessionResponse({
    required this.sessionId,
    required this.qrPayload,
    required this.expiresAt,
    required this.status,
  });

  factory CaptureSessionResponse.fromJson(Map<String, dynamic> json) =>
    CaptureSessionResponse(
      sessionId: json['session_id'],
      qrPayload: json['qr_payload'],
      expiresAt: DateTime.parse(json['expires_at']),
      status: json['status'],
    );
}

class ClaimResponse {
  final String sessionId;
  final String status;
  final DateTime claimedAt;

  ClaimResponse({
    required this.sessionId,
    required this.status,
    required this.claimedAt,
  });

  factory ClaimResponse.fromJson(Map<String, dynamic> json) => ClaimResponse(
    sessionId: json['session_id'],
    status: json['status'],
    claimedAt: DateTime.parse(json['claimed_at']),
  );
}

class UploadResponse {
  final String sessionId;
  final String documentId;
  final String status;
  final int pageCount;
  final DateTime uploadedAt;

  UploadResponse({
    required this.sessionId,
    required this.documentId,
    required this.status,
    required this.pageCount,
    required this.uploadedAt,
  });

  factory UploadResponse.fromJson(Map<String, dynamic> json) => UploadResponse(
    sessionId: json['session_id'],
    documentId: json['document_id'],
    status: json['status'],
    pageCount: json['page_count'],
    uploadedAt: DateTime.parse(json['uploaded_at']),
  );
}

class SessionDetailResponse {
  final String sessionId;
  final String status;
  final DateTime expiresAt;
  final ExtractionResult? result;

  SessionDetailResponse({
    required this.sessionId,
    required this.status,
    required this.expiresAt,
    this.result,
  });

  factory SessionDetailResponse.fromJson(Map<String, dynamic> json) =>
    SessionDetailResponse(
      sessionId: json['id'],
      status: json['status'],
      expiresAt: DateTime.parse(json['expires_at']),
      result: json['result'] != null
        ? ExtractionResult.fromJson(json['result'])
        : null,
    );
}

class CancelResponse {
  final String sessionId;
  final String status;

  CancelResponse({required this.sessionId, required this.status});

  factory CancelResponse.fromJson(Map<String, dynamic> json) => CancelResponse(
    sessionId: json['session_id'],
    status: json['status'],
  );
}
```

## FILE 4: Auth Service (lib/services/auth_service.dart)

```dart
// lib/services/auth_service.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:uuid/uuid.dart';
import 'dart:async';
import 'api_client.dart';

class AuthService {
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _deviceIdKey = 'device_id';
  static const _userKey = 'user';

  final FlutterSecureStorage _secureStorage;
  final ApiClient _apiClient;

  AuthService({
    required FlutterSecureStorage secureStorage,
    required ApiClient apiClient,
  })  : _secureStorage = secureStorage,
        _apiClient = apiClient;

  // Get stored access token
  Future<String?> getAccessToken() async {
    return await _secureStorage.read(key: _accessTokenKey);
  }

  // Get stored refresh token
  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: _refreshTokenKey);
  }

  // Get device ID (create if not exists)
  Future<String> getDeviceId() async {
    String? deviceId = await _secureStorage.read(key: _deviceIdKey);
    if (deviceId == null) {
      deviceId = const Uuid().v4();
      await _secureStorage.write(key: _deviceIdKey, value: deviceId);
    }
    return deviceId;
  }

  // Login
  Future<void> login({
    required String username,
    required String password,
    required String deviceName,
  }) async {
    final deviceId = await getDeviceId();
    
    final request = LoginRequest(
      username: username,
      password: password,
      deviceName: deviceName,
      platform: 'android', // or detect platform
    );

    final response = await _apiClient.login(request);

    await _secureStorage.write(key: _accessTokenKey, value: response.accessToken);
    await _secureStorage.write(key: _refreshTokenKey, value: response.refreshToken);
    await _secureStorage.write(key: _userKey, value: response.user.id);
  }

  // Logout
  Future<void> logout() async {
    final deviceId = await getDeviceId();
    await _apiClient.logout(LogoutRequest(deviceId: deviceId));
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
  }

  // Refresh token (called automatically before expiry)
  Future<void> refreshToken() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null) throw Exception('No refresh token');

    final request = RefreshTokenRequest(refreshToken: refreshToken);
    final response = await _apiClient.refreshToken(request);

    await _secureStorage.write(key: _accessTokenKey, value: response.accessToken);
  }

  // Check if logged in
  Future<bool> isLoggedIn() async {
    final accessToken = await getAccessToken();
    if (accessToken == null) return false;

    // Check if token is expired
    return !JwtDecoder.isExpired(accessToken);
  }

  // Get remaining token validity (seconds)
  Future<int> getTokenExpiresIn() async {
    final accessToken = await getAccessToken();
    if (accessToken == null) return 0;

    final expirationDate = JwtDecoder.getExpirationDate(accessToken);
    return expirationDate.difference(DateTime.now()).inSeconds;
  }
}
```

## FILE 5: Upload Service (lib/services/upload_service.dart)

```dart
// lib/services/upload_service.dart
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:retrofit/retrofit.dart';
import 'api_client.dart';

class UploadService {
  final ApiClient _apiClient;
  final int maxRetries = 3;

  UploadService({required ApiClient apiClient}) : _apiClient = apiClient;

  // Compute SHA-256 checksum of files
  Future<String> computeChecksum(List<File> files) async {
    final bytes = <int>[];
    for (final file in files) {
      bytes.addAll(await file.readAsBytes());
    }
    return sha256.convert(bytes).toString();
  }

  // Upload document (with retry logic)
  Future<UploadResponse> uploadDocument({
    required String sessionId,
    required List<File> files,
    required Function(double) onProgress,
  }) async {
    final checksum = await computeChecksum(files);

    // Convert files to MultipartFile
    final multipartFiles = <MultipartFile>[];
    for (final file in files) {
      final fileBytes = await file.readAsBytes();
      multipartFiles.add(
        MultipartFile.fromBytes(
          fileBytes,
          filename: file.path.split('/').last,
        ),
      );
    }

    int attempts = 0;
    while (attempts < maxRetries) {
      try {
        final response = await _apiClient.uploadDocument(
          sessionId,
          multipartFiles,
          checksum,
          files.length,
        );
        return response;
      } catch (e) {
        attempts++;
        if (attempts >= maxRetries) rethrow;
        // Exponential backoff
        await Future.delayed(Duration(seconds: 2 * attempts));
      }
    }

    throw Exception('Upload failed after $maxRetries attempts');
  }
}
```

## FILE 6: Riverpod Providers (lib/providers/auth_provider.dart)

```dart
// lib/providers/auth_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';

// Auth service provider
final authServiceProvider = Provider<AuthService>((ref) {
  // Initialize with actual dependencies
  throw UnimplementedError('Initialize in main.dart');
});

// Logged in state provider
final isLoggedInProvider = FutureProvider<bool>((ref) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.isLoggedIn();
});

// Login provider
final loginProvider = FutureProvider.family<void, LoginParams>((ref, params) async {
  final authService = ref.watch(authServiceProvider);
  await authService.login(
    username: params.username,
    password: params.password,
    deviceName: params.deviceName,
  );
  // Invalidate logged in state to trigger refresh
  ref.refresh(isLoggedInProvider);
});

// Logout provider
final logoutProvider = FutureProvider<void>((ref) async {
  final authService = ref.watch(authServiceProvider);
  await authService.logout();
  ref.refresh(isLoggedInProvider);
});

class LoginParams {
  final String username;
  final String password;
  final String deviceName;

  LoginParams({
    required this.username,
    required this.password,
    required this.deviceName,
  });
}
```

## FILE 7: Capture Provider (lib/providers/capture_provider.dart)

```dart
// lib/providers/capture_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/capture.dart';
import '../services/api_client.dart';

// Capture service provider
final captureServiceProvider = Provider<CaptureService>((ref) {
  throw UnimplementedError('Initialize in main.dart');
});

// Create session provider
final createSessionProvider = FutureProvider.family<CaptureSessionResponse, String>(
  (ref, intent) async {
    final service = ref.watch(captureServiceProvider);
    return await service.createSession(intent: intent);
  },
);

// Claim session provider
final claimSessionProvider = FutureProvider.family<ClaimResponse, ClaimParams>(
  (ref, params) async {
    final service = ref.watch(captureServiceProvider);
    return await service.claimSession(
      sessionId: params.sessionId,
      oneTimeToken: params.oneTimeToken,
      deviceId: params.deviceId,
    );
  },
);

// Get session details provider (polling)
final sessionDetailsProvider = FutureProvider.family<SessionDetailResponse, String>(
  (ref, sessionId) async {
    final service = ref.watch(captureServiceProvider);
    return await service.getSession(sessionId);
  },
);

class ClaimParams {
  final String sessionId;
  final String oneTimeToken;
  final String deviceId;

  ClaimParams({
    required this.sessionId,
    required this.oneTimeToken,
    required this.deviceId,
  });
}

class CaptureService {
  final ApiClient _apiClient;

  CaptureService({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<CaptureSessionResponse> createSession({required String intent}) async {
    return await _apiClient.createSession(
      CreateSessionRequest(intent: intent),
    );
  }

  Future<ClaimResponse> claimSession({
    required String sessionId,
    required String oneTimeToken,
    required String deviceId,
  }) async {
    return await _apiClient.claimSession(
      sessionId,
      ClaimSessionRequest(
        oneTimeToken: oneTimeToken,
        deviceId: deviceId,
      ),
    );
  }

  Future<SessionDetailResponse> getSession(String sessionId) async {
    return await _apiClient.getSession(sessionId);
  }

  Future<UploadResponse> uploadDocument({
    required String sessionId,
    required List<dynamic> files,
    required String checksum,
    required int pageCount,
  }) async {
    // Convert to MultipartFile list and upload
    final multipartFiles = <MultipartFile>[];
    // ... conversion logic
    return await _apiClient.uploadDocument(
      sessionId,
      multipartFiles,
      checksum,
      pageCount,
    );
  }
}
```

## FILE 8: Main App Entry (lib/main.dart)

```dart
// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'services/auth_service.dart';
import 'services/api_client.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'config/theme.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = _buildRouter(ref);

    return MaterialApp.router(
      title: 'Twist ERP Mobile',
      theme: appTheme,
      routerConfig: router,
    );
  }

  GoRouter _buildRouter(WidgetRef ref) {
    return GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        // Add more routes
      ],
      redirect: (context, state) async {
        final isLoggedIn = await ref.read(isLoggedInProvider.future);
        
        if (!isLoggedIn && state.subloc != '/login') {
          return '/login';
        }
        
        if (isLoggedIn && state.subloc == '/login') {
          return '/home';
        }
        
        return null;
      },
    );
  }
}

// Initialize providers
final dioProvider = Provider<Dio>((ref) {
  return Dio()
    ..options.baseUrl = 'https://erp.example.com'
    ..options.connectTimeout = const Duration(seconds: 30)
    ..options.receiveTimeout = const Duration(seconds: 30);
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = ref.watch(dioProvider);
  return ApiClient(dio);
});

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});
```

---

**End of Flutter Mobile App Files**
