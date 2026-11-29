import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// Talks to the refresh and logout routes; the refresh token is an HttpOnly cookie the app never reads.
class SessionApi {
  SessionApi(this._dio);

  final Dio _dio;

  Future<String?> refresh() async {
    try {
      return (await _dio.post<Map<String, dynamic>>('/auth/refresh')).data?['accessToken'] as String?;
    } on DioException {
      return null;
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException {
      // The session ends locally either way.
    }
  }
}

final sessionApiProvider = Provider<SessionApi>(
  (ref) => SessionApi(Dio(BaseOptions(baseUrl: apiBaseUrl, extra: {'withCredentials': true}))),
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
    state = const AsyncData(null);
  }
}

final sessionProvider = AsyncNotifierProvider<Session, String?>(Session.new);
