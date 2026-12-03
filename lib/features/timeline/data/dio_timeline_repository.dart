import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../domain/timeline_repository.dart';

DateTime? _date(Object? v) => v is String ? DateTime.parse(v) : null;

TimelineItem timelineItemFromJson(Map<String, dynamic> j) => TimelineItem(
      id: j['id'] as String,
      title: j['title'] as String?,
      category: j['category'] as String?,
      customLabel: j['customLabel'] as String?,
      openingDate: _date(j['openingDate']),
      openingTime: j['openingTime'] as String?,
      unlockAt: _date(j['unlockAt']),
      coverUrl: j['coverUrl'] as String?,
      displayStatus: DisplayStatus.values.byName(j['displayStatus'] as String),
      role: CapsuleRole.values.byName(j['role'] as String),
      senderName: j['senderName'] as String?,
      readyToOpen: j['readyToOpen'] == true,
      sealedAt: _date(j['sealedAt']),
    );

class DioTimelineRepository implements TimelineRepository {
  DioTimelineRepository(this._dio, {this.report});

  final Dio _dio;
  final void Function(Object, StackTrace)? report;

  @override
  Future<TimelinePage> page(TimelineQuery query, {String? cursor}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/timeline', queryParameters: {
        'sort': query.sort.name,
        'status': ?query.status?.name,
        'category': ?query.category,
        'role': ?query.role?.name,
        'cursor': ?cursor,
      });
      return TimelinePage(
        items: [for (final i in res.data!['items'] as List) timelineItemFromJson(i as Map<String, dynamic>)],
        nextCursor: res.data!['nextCursor'] as String?,
        counts: {
          for (final MapEntry(:key, :value) in ((res.data!['counts'] as Map<String, dynamic>?) ?? const {}).entries)
            DisplayStatus.values.byName(key): value as int,
        },
      );
    } catch (e, st) {
      throw appErrorFrom(e, stack: st, report: report);
    }
  }
}
