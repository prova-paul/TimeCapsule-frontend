import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'core/reporting/error_reporter.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/time/browser_time_zone.dart';
import 'core/widgets/phone_column.dart';
import 'features/profile/presentation/time_zone_prompt.dart';
import 'features/timeline/data/view_prefs_store.dart';

Future<void> main() async {
  usePathUrlStrategy(); // emailed links like /verify?token=… must open their screen
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([initDeviceTimeZone(), initViewPrefs()]); // no-ops on web
  final container = ProviderContainer();
  container.read(errorReporterProvider)?.install();
  runApp(UncontrolledProviderScope(container: container, child: const TimeCapsuleApp()));
  // Web builds hide the semantics tree by default; Playwright and screen readers need it.
  SemanticsBinding.instance.ensureSemantics();
}

class TimeCapsuleApp extends ConsumerWidget {
  const TimeCapsuleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'TimeCapsule',
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => PhoneColumn(child: TimeZonePrompt(child: child!)),
    );
  }
}
