import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/reporting/error_reporter.dart';
import 'data/dio_ai_repository.dart';
import 'domain/ai_repository.dart';

final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => DioAiRepository(ref.read(dioProvider), report: ref.read(errorReporterProvider)?.report),
);
