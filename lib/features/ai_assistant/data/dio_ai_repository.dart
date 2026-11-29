import 'package:dio/dio.dart';

import '../../../core/errors/app_error.dart';
import '../domain/ai_repository.dart';

class DioAiRepository implements AiRepository {
  DioAiRepository(this._dio, {this.report});

  final Dio _dio;
  final void Function(Object, StackTrace)? report;

  @override
  Future<Generation> generate(GenerationInput input) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/ai/generate', data: {
        'description': input.description,
        'tone': input.tone.name,
        if (input.recipient case final r? when r.isNotEmpty) 'recipient': r,
        if (input.occasion case final o? when o.isNotEmpty) 'occasion': o,
      });
      return Generation(text: res.data!['text'] as String, remainingToday: res.data!['remainingToday'] as int);
    } catch (e, st) {
      throw appErrorFrom(e, stack: st, report: report);
    }
  }
}
