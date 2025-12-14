import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../models/auth_models.dart';
import '../storage/secure_store.dart';

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(
    client: ref.read(apiClientProvider),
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
  void setPlatform(String? value) => state = state.copyWith(platform: value ?? 'android');

  Future<void> login(BuildContext context) async {
    state = state.copyWith(isLoading: true, error: null);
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
        companyId: response.user.company.id,
      );
      state = state.copyWith(isLoading: false, error: null, isAuthenticated: true);
    } catch (err) {
      state = state.copyWith(isLoading: false, error: 'Login failed. Please retry.');
    }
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
