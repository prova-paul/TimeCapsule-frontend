import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/reporting/error_reporter.dart';
import 'data/dio_capsule_details_repository.dart';
import 'domain/capsule_details_repository.dart';

final capsuleDetailsRepositoryProvider = Provider<CapsuleDetailsRepository>(
  (ref) => DioCapsuleDetailsRepository(ref.read(dioProvider), report: ref.read(errorReporterProvider)?.report),
);

final capsuleDetailsProvider = FutureProvider.autoDispose.family<CapsuleDetails, String>(
  (ref, id) => ref.read(capsuleDetailsRepositoryProvider).fetch(id),
);
