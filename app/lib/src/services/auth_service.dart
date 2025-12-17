import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../models/auth_models.dart';
import '../storage/secure_store.dart';
import '../utils/error_handler.dart';
import 'logging_service.dart';

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(
    client: ref.watch(apiClientProvider),
    store: ref.read(secureStoreProvider),
  ),
);

class AuthController extends StateNotifier<AuthState> {
  AuthController({required ApiClient client, required SecureStore store})
      : _client = client,
        _store = store,
        super(AuthState.initial());

  final ApiClient _client;
  final SecureStore _store;

  void setUsername(String value) => state = state.copyWith(username: value);
  void setPassword(String value) => state = state.copyWith(password: value);
  void setDeviceName(String value) => state = state.copyWith(deviceName: value);
  void setPlatform(String? value) =>
      state = state.copyWith(platform: value ?? 'android');

  /// Check if user is currently authenticated
  Future<bool> checkAuthStatus() async {
    final token = await _store.readAccessToken();
    final isAuthenticated = token != null && token.isNotEmpty;
    state = state.copyWith(isAuthenticated: isAuthenticated);
    return isAuthenticated;
  }

  /// Login with username and password
  Future<bool> login(BuildContext context) async {
    // Validate inputs
    if (state.username.isEmpty) {
      state = state.copyWith(error: 'Username is required');
      return false;
    }
    if (state.password.isEmpty) {
      state = state.copyWith(error: 'Password is required');
      return false;
    }
    if (state.deviceName.isEmpty) {
      state = state.copyWith(error: 'Device name is required');
      return false;
    }

    state = state.copyWith(isLoading: true, error: null);
    log.logAction('login_attempt', data: {'username': state.username});

    try {
      final response = await _client.login(
        username: state.username,
        password: state.password,
        deviceName: state.deviceName,
        platform: state.platform,
      );

      await _store.saveTokens(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
        deviceId: response.deviceId,
        companyId: response.user.company.id.isNotEmpty
            ? response.user.company.id
            : 'default',
      );

      // Set user context for error reporting
      await log.setUser(
        id: response.user.id.isNotEmpty ? response.user.id : state.username,
        username: response.user.username.isNotEmpty
            ? response.user.username
            : state.username,
        data: {'company_id': response.user.company.id},
      );

      log.logAction('login_success', data: {'username': state.username});

      state = state.copyWith(
        isLoading: false,
        error: null,
        isAuthenticated: true,
      );

      return true;
    } on DioException catch (e) {
      final error = NetworkException.fromDioError(e);
      log.error('Login failed', error: e, data: {'code': error.code});

      String message;
      if (error.statusCode == 401) {
        message = 'Invalid username or password';
      } else if (error.statusCode == 403) {
        message = 'Account is disabled or locked';
      } else {
        message = error.message;
      }

      state = state.copyWith(isLoading: false, error: message);
      return false;
    } catch (e, stackTrace) {
      log.error('Login unexpected error', error: e, stackTrace: stackTrace);
      state = state.copyWith(
        isLoading: false,
        error: ErrorHandler.getUserMessage(e),
      );
      return false;
    }
  }

  /// Logout and clear credentials
  Future<void> logout(BuildContext context) async {
    log.logAction('logout');

    try {
      await _client.logout();
    } catch (_) {
      // Ignore logout API errors
    }

    await _store.clear();
    await log.clearUser();

    state = AuthState.initial();

    if (context.mounted) {
      context.go('/');
    }
  }

  /// Refresh the access token
  Future<bool> refreshToken() async {
    final refreshToken = await _store.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      log.warning('No refresh token available');
      return false;
    }

    try {
      final response = await _client.refreshToken(refreshToken: refreshToken);

      await _store.saveTokens(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
        deviceId: response.deviceId,
        companyId: response.user.company.id,
      );

      log.info('Token refreshed successfully');
      return true;
    } on DioException catch (e) {
      log.error('Token refresh failed', error: e);
      return false;
    } catch (e) {
      log.error('Token refresh unexpected error', error: e);
      return false;
    }
  }

  /// Clear any error message
  void clearError() {
    state = state.copyWith(error: null);
  }
}

class AuthState {
  const AuthState({
    required this.username,
    required this.password,
    required this.deviceName,
    required this.platform,
    required this.isLoading,
    required this.isAuthenticated,
    required this.error,
  });

  factory AuthState.initial() => const AuthState(
        username: '',
        password: '',
        deviceName: 'My Device',
        platform: 'android',
        isLoading: false,
        isAuthenticated: false,
        error: null,
      );

  final String username;
  final String password;
  final String deviceName;
  final String platform;
  final bool isLoading;
  final bool isAuthenticated;
  final String? error;

  AuthState copyWith({
    String? username,
    String? password,
    String? deviceName,
    String? platform,
    bool? isLoading,
    bool? isAuthenticated,
    String? error,
  }) {
    return AuthState(
      username: username ?? this.username,
      password: password ?? this.password,
      deviceName: deviceName ?? this.deviceName,
      platform: platform ?? this.platform,
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      error: error,
    );
  }
}
