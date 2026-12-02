import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/files/image_picker.dart';
import '../domain/capsule_draft.dart';

PhotoItem photoFromJson(Map<String, dynamic> j, [String? url]) => PhotoItem(
      id: j['id'] as String,
      url: url ?? j['url'] as String,
      caption: j['caption'] as String?,
      description: j['description'] as String?,
    );

CapsuleDraft draftFromJson(Map<String, dynamic> j) => CapsuleDraft(
      id: j['id'] as String,
      status: j['status'] as String,
      title: j['title'] as String?,
      category: Category.values.asNameMap()[j['category']],
      customLabel: j['customLabel'] as String?,
      message: j['message'] as String?,
      coverUrl: j['coverUrl'] as String?,
      ownerName: j['ownerName'] as String?,
      photos: [for (final p in (j['photos'] as List?) ?? const []) photoFromJson(p as Map<String, dynamic>)],
      openingDate: switch (j['openingDate']) {
        final String d => DateTime.parse(d),
        _ => null,
      },
      openingTime: j['openingTime'] as String?,
      recipient: switch (j['recipient']) {
        {'isSelf': final bool isSelf, 'name': final String name, 'email': final String email} => Recipient(isSelf: isSelf, name: name, email: email),
        _ => null,
      },
    );

String dateOnly(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Empty text is stored as null so a Draft may stay incomplete.
Map<String, Object?> draftToJson(DraftInput i) {
  String? orNull(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
  return {
    'title': orNull(i.title),
    'category': i.category?.name,
    'customLabel': i.category == Category.other ? orNull(i.customLabel) : null,
    'message': ?i.message,
    'openingDate': i.openingDate == null ? null : dateOnly(i.openingDate!),
    'openingTime': i.openingTime,
    if (i.aiAssisted) 'aiAssisted': true,
  };
}

class DioCapsuleEditorRepository implements CapsuleEditorRepository {
  DioCapsuleEditorRepository(this._dio, {this.report});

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
  Future<CapsuleDraft> fetch(String id) => _call(() async => draftFromJson((await _dio.get<Map<String, dynamic>>('/capsules/$id')).data!));

  @override
  Future<CapsuleDraft> create(DraftInput input) =>
      _call(() async => draftFromJson((await _dio.post<Map<String, dynamic>>('/capsules', data: draftToJson(input))).data!));

  @override
  Future<CapsuleDraft> update(String id, DraftInput input) =>
      _call(() async => draftFromJson((await _dio.patch<Map<String, dynamic>>('/capsules/$id', data: draftToJson(input))).data!));

  @override
  Future<void> delete(String id) => _call(() => _dio.delete<void>('/capsules/$id'));

  @override
  Future<CapsuleDraft> setRecipient(String id, RecipientInput input) => _call(() async {
        final body = input.isSelf ? {'isSelf': true} : {'recipientName': input.name, 'recipientEmail': input.email};
        return draftFromJson((await _dio.post<Map<String, dynamic>>('/capsules/$id/recipient', data: body)).data!);
      });

  @override
  Future<PhotoItem> addPhoto(String id, PickedImage image, {void Function(double)? onProgress}) => _call(() async {
        final form = FormData.fromMap({'file': MultipartFile.fromBytes(image.bytes, filename: image.name, contentType: DioMediaType.parse(image.mimeType))});
        final res = await _dio.post<Map<String, dynamic>>(
          '/capsules/$id/photos',
          data: form,
          onSendProgress: (sent, total) => onProgress?.call(total > 0 ? sent / total : 0),
        );
        // The new Photo's URL comes with the next Draft read; show the local bytes until then.
        return photoFromJson(res.data!, '');
      });

  @override
  Future<PhotoItem> updatePhoto(String capsuleId, String photoId, {String? caption, String? description}) => _call(() async {
        final res = await _dio.patch<Map<String, dynamic>>('/capsules/$capsuleId/photos/$photoId', data: {'caption': caption, 'description': description});
        return photoFromJson(res.data!, '');
      });

  @override
  Future<void> seal(String id) => _call(() => _dio.post<void>('/capsules/$id/seal'));

  @override
  Future<CapsuleDraft> uploadCover(String id, PickedImage image, {void Function(double)? onProgress}) => _call(() async {
        final form = FormData.fromMap({'file': MultipartFile.fromBytes(image.bytes, filename: image.name, contentType: DioMediaType.parse(image.mimeType))});
        final res = await _dio.put<Map<String, dynamic>>(
          '/capsules/$id/cover',
          data: form,
          onSendProgress: (sent, total) => onProgress?.call(total > 0 ? sent / total : 0),
        );
        return draftFromJson(res.data!);
      });

  @override
  Future<CapsuleDraft> clearRecipient(String id) => _call(() async {
        await _dio.delete<void>('/capsules/$id/recipient');
        return fetch(id);
      });
}
