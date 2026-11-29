import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';

/// BR-04: only the error's type and stack leave the browser, never its message.
Map<String, String> scrubbedReport(Object error, StackTrace stack) {
  final text = stack.toString();
  return {
    'type': error.runtimeType.toString(),
    'stack': text.length > 10000 ? text.substring(0, 10000) : text,
  };
}

/// Sends uncaught errors to the API, which forwards them to Sentry (keeps Sentry out of the CSP).
class ErrorReporter {
  ErrorReporter(this._dio);

  final Dio _dio;

  void report(Object error, StackTrace stack) {
    // Fire and forget: reporting must never throw into the app.
    unawaited(_dio.post<void>('/client-errors', data: scrubbedReport(error, stack)).then((_) {}, onError: (_) {}));
  }

  void install() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      report(details.exception, details.stack ?? StackTrace.current);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack);
      return true;
    };
  }
}

/// Null when no API is configured (tests, local runs without a backend).
final errorReporterProvider = Provider<ErrorReporter?>(
  (ref) => apiBaseUrl.isEmpty ? null : ErrorReporter(Dio(BaseOptions(baseUrl: apiBaseUrl))),
);
