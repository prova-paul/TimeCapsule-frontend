import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/reporting/error_reporter.dart';
import 'data/dio_timeline_repository.dart';
import 'data/view_prefs_store.dart';
import 'domain/timeline_repository.dart';

final timelineRepositoryProvider = Provider<TimelineRepository>(
  (ref) => DioTimelineRepository(ref.read(dioProvider), report: ref.read(errorReporterProvider)?.report),
);

final viewPrefsStoreProvider = Provider<ViewPrefsStore>((ref) => BrowserViewPrefsStore());
