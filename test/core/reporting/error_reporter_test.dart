import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/reporting/error_reporter.dart';

void main() {
  test('Scrubbing test: the report holds the error type and stack, never its text', () {
    const secret = 'Dear Mum, open this in 2040';
    final report = scrubbedReport(StateError(secret), StackTrace.fromString('#0 main (main.dart:1:2)'));

    expect(report.toString(), isNot(contains(secret)));
    expect(report, {'type': 'StateError', 'stack': '#0 main (main.dart:1:2)'});
  });

  test('Long stacks are cut to the API limit', () {
    final report = scrubbedReport(Exception(), StackTrace.fromString('x' * 20000));
    expect(report['stack']!.length, 10000);
  });
}
