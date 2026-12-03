import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import '../notifications/unlock_alerts.dart';
import 'token_store.dart';

/// Talks to the refresh and logout routes. Web: the refresh token is an HttpOnly cookie the app
/// never reads. Native: it is sent in the body and kept in [TokenStore] (ADR-0015).
class SessionApi {
  SessionApi(this._dio, [this._store]) {
    useNativeAuth(_dio, _store);
  }

  final Dio _dio;
  final TokenStore? _store;

  Future<String?> refresh() async {
    final store = _store;
    final token = await store?.read().catchError((Object _) => null);
    if (store != null && token == null) return null;
    try {
      final res = await _dio.post<Map<String, dynamic>>('/auth/refresh', data: store == null ? null : {'refreshToken': token});
      return res.data?['accessToken'] as String?;
    } on DioException catch (e) {
      // Refused means the token is dead; offline keeps it for the next try.
      if (e.response?.statusCode == 401) await store?.write(null).catchError((Object _) {});
      return null;
    }
  }

  Future<void> logout() async {
    final store = _store;
    try {
      await _dio.post<void>('/auth/logout', data: store == null ? null : {'refreshToken': await store.read().catchError((Object _) => null)});
    } on DioException {
      // The session ends locally either way.
    }
    await store?.write(null).catchError((Object _) {});
  }
}

final sessionApiProvider = Provider<SessionApi>(
  (ref) => SessionApi(Dio(BaseOptions(baseUrl: apiBaseUrl, extra: {'withCredentials': true})), ref.read(tokenStoreProvider)),
);

/// The access token, held in memory only; null when signed out.
class Session extends AsyncNotifier<String?> {
  Future<String?>? _refreshing;

  @override
  Future<String?> build() => ref.read(sessionApiProvider).refresh();

  void signIn(String accessToken) => state = AsyncData(accessToken);

  void expire() => state = const AsyncData(null);

  /// One refresh at a time: parallel refreshes would reuse a rotated token and revoke every session.
  Future<String?> refresh() => _refreshing ??= () async {
        try {
          final token = await ref.read(sessionApiProvider).refresh();
          state = AsyncData(token);
          return token;
        } finally {
          _refreshing = null;
        }
      }();

  Future<void> logout() async {
    await ref.read(sessionApiProvider).logout();
    await ref.read(unlockAlertsProvider).clear(); // the next person on this phone gets none of these
    state = const AsyncData(null);
  }
}

final sessionProvider = AsyncNotifierProvider<Session, String?>(Session.new);
