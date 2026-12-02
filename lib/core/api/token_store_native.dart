import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_store.dart';

TokenStore? tokenStore() => _SecureTokenStore();

/// iOS Keychain / Android Keystore-backed storage; never plain preferences (ADR-0015).
class _SecureTokenStore implements TokenStore {
  static const _key = 'tc_refresh';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? token) => token == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: token);
}
