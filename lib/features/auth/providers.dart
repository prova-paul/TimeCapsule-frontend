import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/reporting/error_reporter.dart';
import 'data/dio_auth_repository.dart';
import 'domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => DioAuthRepository(ref.read(dioProvider), report: ref.read(errorReporterProvider)?.report),
);
