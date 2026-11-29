import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../domain/auth_repository.dart';

class DioAuthRepository implements AuthRepository {
  DioAuthRepository(this._dio, {this.report});

  final Dio _dio;
  final void Function(Object, StackTrace)? report;

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } catch (e, st) {
      throw appErrorFrom(e, stack: st, report: report);
    }
  }

  @override
  Future<void> signUp({required String fullName, required String email, required String password, required String timeZone}) =>
      _call(() => _dio.post<void>('/auth/sign-up', data: {'fullName': fullName, 'email': email, 'password': password, 'timeZone': timeZone}));

  @override
  Future<void> verify(String token) => _call(() => _dio.post<void>('/auth/verify', data: {'token': token}));

  @override
  Future<void> forgotPassword(String email) => _call(() => _dio.post<void>('/auth/forgot', data: {'email': email}));

  @override
  Future<void> resetPassword(String token, String password) =>
      _call(() => _dio.post<void>('/auth/reset', data: {'token': token, 'password': password}));

  @override
  Future<String> login(String email, String password) => _call(() async {
        final res = await _dio.post<Map<String, dynamic>>('/auth/login', data: {'email': email, 'password': password});
        return res.data!['accessToken'] as String;
      });
}
