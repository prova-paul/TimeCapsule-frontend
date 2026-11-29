import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../domain/profile_repository.dart';

Profile profileFromJson(Map<String, dynamic> j) => Profile(
      fullName: j['fullName'] as String,
      email: j['email'] as String,
      homeTimeZone: j['homeTimeZone'] as String,
      remindersEnabled: j['remindersEnabled'] as bool,
    );

class DioProfileRepository implements ProfileRepository {
  DioProfileRepository(this._dio, {this.report});

  final Dio _dio;
  final void Function(Object, StackTrace)? report;

  @override
  Future<Profile> fetch() async {
    try {
      return profileFromJson((await _dio.get<Map<String, dynamic>>('/profile')).data!);
    } catch (e, st) {
      throw appErrorFrom(e, stack: st, report: report);
    }
  }
}
