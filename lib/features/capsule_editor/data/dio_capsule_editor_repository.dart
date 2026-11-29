import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../domain/capsule_draft.dart';

CapsuleDraft draftFromJson(Map<String, dynamic> j) => CapsuleDraft(
      id: j['id'] as String,
      status: j['status'] as String,
      title: j['title'] as String?,
      category: Category.values.asNameMap()[j['category']],
      customLabel: j['customLabel'] as String?,
      message: j['message'] as String?,
    );

/// Empty text is stored as null so a Draft may stay incomplete.
Map<String, Object?> draftToJson(DraftInput i) {
  String? orNull(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
  return {
    'title': orNull(i.title),
    'category': i.category?.name,
    'customLabel': i.category == Category.other ? orNull(i.customLabel) : null,
    'message': ?i.message,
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
}
