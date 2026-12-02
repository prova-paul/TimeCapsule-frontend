import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';
import 'token_store.dart';

/// The only value the build receives (`--dart-define=API_BASE_URL`).
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Adds the in-memory access token; on 401 refreshes once and retries, else ends the session (ADR-0007).
Dio buildApiDio(
  String baseUrl, {
  required String? Function() token,
  required Future<String?> Function() refresh,
  required void Function() onExpired,
  TokenStore? store,
}) {
  // withCredentials: the browser sends the HttpOnly refresh cookie cross-origin.
  final dio = Dio(BaseOptions(baseUrl: baseUrl, extra: {'withCredentials': true}));
  useNativeAuth(dio, store);
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      final t = token();
      if (t != null) options.headers['Authorization'] = 'Bearer $t';
      handler.next(options);
    },
    onError: (error, handler) async {
      final options = error.requestOptions;
      if (error.response?.statusCode != 401 || options.path.startsWith('/auth/')) return handler.next(error);
      if (options.extra['retried'] != true && await refresh() != null) {
        try {
          return handler.resolve(await dio.fetch(options..extra['retried'] = true));
        } on DioException catch (e) {
          return handler.next(e);
        }
      }
      onExpired();
      handler.next(error);
    },
  ));
  return dio;
}

final dioProvider = Provider<Dio>((ref) {
  final session = ref.read(sessionProvider.notifier);
  return buildApiDio(apiBaseUrl, token: () => ref.read(sessionProvider).value, refresh: session.refresh, onExpired: session.expire, store: ref.read(tokenStoreProvider));
});
