import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../domain/capsule_details_repository.dart';

DateTime? _date(Object? v) => v is String ? DateTime.parse(v) : null;

CapsuleDetails capsuleDetailsFromJson(Map<String, dynamic> j) {
  final recipient = j['recipient'] as Map<String, dynamic>?;
  return CapsuleDetails(
    id: j['id'] as String,
    title: j['title'] as String?,
    category: j['category'] as String?,
    customLabel: j['customLabel'] as String?,
    openingDate: _date(j['openingDate']),
    unlockAt: _date(j['unlockAt']),
    coverUrl: j['coverUrl'] as String?,
    recipientName: recipient?['name'] as String?,
    recipientEmail: recipient?['email'] as String?,
    isOwner: j['isOwner'] as bool,
    sealed: j['status'] == 'sealed',
    unlocked: j['unlocked'] as bool,
    message: j['message'] as String?,
    ownerName: j['ownerName'] as String?,
    recipientIsSelf: recipient?['isSelf'] == true,
    photos: [
      for (final p in (j['photos'] as List?) ?? const [])
        CapsulePhoto(
          id: (p as Map<String, dynamic>)['id'] as String,
          url: p['url'] as String,
          caption: p['caption'] as String?,
          description: p['description'] as String?,
        ),
    ],
  );
}

class DioCapsuleDetailsRepository implements CapsuleDetailsRepository {
  DioCapsuleDetailsRepository(this._dio, {this.report});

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
  Future<CapsuleDetails> fetch(String id) => _call(() async => capsuleDetailsFromJson((await _dio.get<Map<String, dynamic>>('/capsules/$id')).data!));

  @override
  Future<void> markOpened(String id) => _call(() => _dio.post<void>('/capsules/$id/opened'));

  @override
  Future<void> deletePermanently(String id) =>
      _call(() => _dio.post<void>('/capsules/$id/delete-permanently', data: {'confirmPermanent': true}));
}
