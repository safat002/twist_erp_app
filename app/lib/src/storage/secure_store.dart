import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

class SecureStore {
  SecureStore() : _storage = const FlutterSecureStorage();
  final FlutterSecureStorage _storage;

  Future<void> saveTokens({required String accessToken, required String refreshToken, required String deviceId, required String companyId}) async {
    await _storage.write(key: 'access_token', value: accessToken);
    await _storage.write(key: 'refresh_token', value: refreshToken);
    await _storage.write(key: 'device_id', value: deviceId);
    await _storage.write(key: 'company_id', value: companyId);
  }

  Future<String?> readAccessToken() => _storage.read(key: 'access_token');
  Future<String?> readRefreshToken() => _storage.read(key: 'refresh_token');
  Future<String?> readDeviceId() => _storage.read(key: 'device_id');
  Future<String?> readCompanyId() => _storage.read(key: 'company_id');

  Future<void> clear() async {
    await _storage.deleteAll();
  }
}
