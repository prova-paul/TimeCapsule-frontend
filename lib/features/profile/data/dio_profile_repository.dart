import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/files/image_picker.dart';
import '../domain/profile_repository.dart';

Profile profileFromJson(Map<String, dynamic> j) => Profile(
      fullName: j['fullName'] as String,
      email: j['email'] as String,
      homeTimeZone: j['homeTimeZone'] as String,
      remindersEnabled: j['remindersEnabled'] as bool,
      avatarUrl: j['avatarUrl'] as String?,
    );

class DioProfileRepository implements ProfileRepository {
  DioProfileRepository(this._dio, {this.report});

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
  Future<Profile> fetch() => _call(() async => profileFromJson((await _dio.get<Map<String, dynamic>>('/profile')).data!));

  @override
  Future<Profile> update({String? fullName, bool? remindersEnabled, String? homeTimeZone}) => _call(() async {
        final res = await _dio.patch<Map<String, dynamic>>('/profile', data: {
          'fullName': ?fullName,
          'remindersEnabled': ?remindersEnabled,
          'homeTimeZone': ?homeTimeZone,
        });
        return profileFromJson(res.data!);
      });

  @override
  Future<String> changePassword(String currentPassword, String newPassword) => _call(() async {
        final res = await _dio.post<Map<String, dynamic>>('/auth/password', data: {'currentPassword': currentPassword, 'newPassword': newPassword});
        return res.data!['accessToken'] as String;
      });

  @override
  Future<Profile> uploadAvatar(PickedImage image) => _call(() async {
        final form = FormData.fromMap({'file': MultipartFile.fromBytes(image.bytes, filename: image.name, contentType: DioMediaType.parse(image.mimeType))});
        return profileFromJson((await _dio.put<Map<String, dynamic>>('/profile/avatar', data: form)).data!);
      });

  @override
  Future<List<String>> timeZones() => _call(() async => [...(await _dio.get<List<dynamic>>('/time-zones')).data!.cast<String>()]);
}
