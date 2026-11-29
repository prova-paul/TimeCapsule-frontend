import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'core/reporting/error_reporter.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/landing_screen.dart';

/// The only value the build receives (`--dart-define=API_BASE_URL`).
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

void main() {
  if (apiBaseUrl.isNotEmpty) ErrorReporter(Dio(BaseOptions(baseUrl: apiBaseUrl))).install();
  runApp(const TimeCapsuleApp());
  // Web builds hide the semantics tree by default; Playwright and screen readers need it.
  SemanticsBinding.instance.ensureSemantics();
}

class TimeCapsuleApp extends StatelessWidget {
  const TimeCapsuleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'TimeCapsule', theme: buildAppTheme(), home: const LandingScreen());
  }
}
