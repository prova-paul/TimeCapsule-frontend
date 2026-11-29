import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../domain/notifications_repository.dart';

const _types = {
  'sealed': NotificationType.sealed,
  'reminder_7d': NotificationType.reminder7d,
  'reminder_1d': NotificationType.reminder1d,
  'unlocked': NotificationType.unlocked,
};

NotificationItem notificationFromJson(Map<String, dynamic> j) => NotificationItem(
      id: j['id'] as String,
      type: _types[j['type']]!,
      capsuleId: j['capsuleId'] as String,
      title: j['title'] as String?,
      openingDate: switch (j['openingDate']) {
        final String d => DateTime.parse(d),
        _ => null,
      },
      read: j['read'] as bool,
    );

class DioNotificationsRepository implements NotificationsRepository {
  DioNotificationsRepository(this._dio, {this.report});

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
  Future<NotificationPage> page({String? cursor}) => _call(() async {
        final res = await _dio.get<Map<String, dynamic>>('/notifications', queryParameters: {'cursor': ?cursor});
        return NotificationPage(
          items: [for (final i in res.data!['items'] as List) notificationFromJson(i as Map<String, dynamic>)],
          nextCursor: res.data!['nextCursor'] as String?,
        );
      });

  @override
  Future<int> unreadCount() => _call(() async => (await _dio.get<Map<String, dynamic>>('/notifications/unread-count')).data!['count'] as int);

  @override
  Future<void> markRead(String id) => _call(() => _dio.post<void>('/notifications/$id/read'));
}
