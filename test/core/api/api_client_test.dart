import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/api_client.dart';

import '../../fakes.dart';

void main() {
  test('Expired access token: one silent refresh, then the request is retried', () async {
    var token = 'old';
    var expired = false;
    final adapter = FakeAdapter((o) => o.headers['Authorization'] == 'Bearer new' ? (200, {'ok': true}) : (401, apiError('SESSION_EXPIRED')));
    final dio = buildApiDio('http://api', token: () => token, refresh: () async => token = 'new', onExpired: () => expired = true)
      ..httpClientAdapter = adapter;

    final res = await dio.get<Map<String, dynamic>>('/profile');

    expect(res.data, {'ok': true});
    expect(adapter.calls, ['GET /profile Bearer old', 'GET /profile Bearer new']);
    expect(expired, isFalse);
  });

  test('Refresh fails: the session ends and the error passes through', () async {
    var expired = false;
    final dio = buildApiDio('http://api', token: () => 'old', refresh: () async => null, onExpired: () => expired = true)
      ..httpClientAdapter = FakeAdapter((_) => (401, apiError('SESSION_EXPIRED')));

    await expectLater(dio.get<void>('/profile'), throwsA(isA<DioException>()));
    expect(expired, isTrue);
  });

  test('auth routes are never retried', () async {
    var refreshed = 0;
    final adapter = FakeAdapter((_) => (401, apiError('INVALID_CREDENTIALS')));
    final dio = buildApiDio('http://api', token: () => null, refresh: () async => (refreshed++, null).$2, onExpired: () {})
      ..httpClientAdapter = adapter;

    await expectLater(dio.post<void>('/auth/login'), throwsA(isA<DioException>()));
    expect(refreshed, 0);
  });

  test('cookies are sent cross-origin (refresh cookie)', () {
    final dio = buildApiDio('http://api', token: () => null, refresh: () async => null, onExpired: () {});
    expect(dio.options.extra['withCredentials'], isTrue);
  });
}
