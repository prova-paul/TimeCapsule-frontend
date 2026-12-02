import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'token_store_native.dart' if (dart.library.js_interop) 'token_store_web.dart' as impl;

/// Where a native app keeps its refresh token (ADR-0015).
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String? token);
}

/// Null on web: there the refresh token is an HttpOnly cookie the app never sees (ADR-0007).
final tokenStoreProvider = Provider<TokenStore?>((ref) => impl.tokenStore());

/// Native only: asks the API for body tokens and keeps every refresh token it returns.
void useNativeAuth(Dio dio, TokenStore? store) {
  if (store == null) return;
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      options.headers['X-Client'] = 'native';
      handler.next(options);
    },
    onResponse: (response, handler) async {
      final data = response.data;
      if (data is Map && data['refreshToken'] is String) {
        // A storage failure must not fail the sign-in; the session is just not remembered.
        await store.write(data['refreshToken'] as String).catchError((Object _) {});
      }
      handler.next(response);
    },
  ));
}
