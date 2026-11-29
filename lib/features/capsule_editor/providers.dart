import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/reporting/error_reporter.dart';
import 'data/dio_capsule_editor_repository.dart';
import 'domain/capsule_draft.dart';

export 'domain/capsule_draft.dart' show CapsuleEditorRepository;

final capsuleEditorRepositoryProvider = Provider<CapsuleEditorRepository>(
  (ref) => DioCapsuleEditorRepository(ref.read(dioProvider), report: ref.read(errorReporterProvider)?.report),
);
