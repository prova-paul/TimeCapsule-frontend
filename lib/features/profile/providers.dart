import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/reporting/error_reporter.dart';
import 'data/dio_profile_repository.dart';
import 'domain/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => DioProfileRepository(ref.read(dioProvider), report: ref.read(errorReporterProvider)?.report),
);
