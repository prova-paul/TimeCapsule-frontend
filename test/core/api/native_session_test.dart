import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/api_client.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/core/api/token_store.dart';

import '../../fakes.dart';

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.token]);
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String? value) async => token = value;
}

class BrokenTokenStore implements TokenStore {
  @override
  Future<String?> read() async => throw Exception('keychain unavailable');

  @override
  Future<void> write(String? value) async => throw Exception('keychain unavailable');
}

/// Native sign-in (ADR-0015): the refresh token travels in the body and lives in secure storage.
void main() {
  late List<RequestOptions> sent;
  FakeAdapter answer((int, Object?) Function(RequestOptions o) handler) => FakeAdapter((o) {
        sent.add(o);
        return handler(o);
      });
  setUp(() => sent = []);

  test('native requests say X-Client: native; log in keeps the refresh token', () async {
    final store = MemoryTokenStore();
    final dio = buildApiDio('http://api', token: () => null, refresh: () async => null, onExpired: () {}, store: store)
      ..httpClientAdapter = answer((_) => (200, {'accessToken': 'a1', 'refreshToken': 'r1'}));

    await dio.post<void>('/auth/login', data: {'email': 'e', 'password': 'p'});

    expect(sent.single.headers['X-Client'], 'native');
    expect(store.token, 'r1');
  });

  test('web requests carry no X-Client header (cookie flow unchanged)', () async {
    final dio = buildApiDio('http://api', token: () => null, refresh: () async => null, onExpired: () {})
      ..httpClientAdapter = answer((_) => (200, {'accessToken': 'a1'}));

    await dio.post<void>('/auth/login');

    expect(sent.single.headers.containsKey('X-Client'), isFalse);
    expect(sent.single.data, isNull);
  });

  test('restart: refresh sends the stored token and keeps the rotated one', () async {
    final store = MemoryTokenStore('r1');
    final dio = Dio();
    final api = SessionApi(dio, store);
    dio.httpClientAdapter = answer((_) => (200, {'accessToken': 'a2', 'refreshToken': 'r2'}));

    expect(await api.refresh(), 'a2');
    expect(sent.single.data, {'refreshToken': 'r1'});
    expect(sent.single.headers['X-Client'], 'native');
    expect(store.token, 'r2');
  });

  test('a refused refresh forgets the token; being offline keeps it', () async {
    final store = MemoryTokenStore('r1');
    final dio = Dio();
    final api = SessionApi(dio, store);
    dio.httpClientAdapter = answer((_) => throw DioException.connectionError(requestOptions: RequestOptions(), reason: 'offline'));
    expect(await api.refresh(), isNull);
    expect(store.token, 'r1');

    dio.httpClientAdapter = answer((_) => (401, apiError('SESSION_EXPIRED')));
    expect(await api.refresh(), isNull);
    expect(store.token, isNull);
  });

  test('no stored token: no refresh call at all', () async {
    final dio = Dio();
    final api = SessionApi(dio, MemoryTokenStore());
    dio.httpClientAdapter = answer((_) => (200, {'accessToken': 'a2', 'refreshToken': 'r2'}));

    expect(await api.refresh(), isNull);
    expect(sent, isEmpty);
  });

  test('log out sends the token and forgets it', () async {
    final store = MemoryTokenStore('r1');
    final dio = Dio();
    final api = SessionApi(dio, store);
    dio.httpClientAdapter = answer((_) => (204, null));

    await api.logout();

    expect(sent.single.path, '/auth/logout');
    expect(sent.single.data, {'refreshToken': 'r1'});
    expect(store.token, isNull);
  });

  test('if secure storage fails, log in still works (the session just is not remembered)', () async {
    final dio = buildApiDio('http://api', token: () => null, refresh: () async => null, onExpired: () {}, store: BrokenTokenStore())
      ..httpClientAdapter = answer((_) => (200, {'accessToken': 'a1', 'refreshToken': 'r1'}));

    final res = await dio.post<Map<String, dynamic>>('/auth/login');

    expect(res.data?['accessToken'], 'a1');
  });
}
