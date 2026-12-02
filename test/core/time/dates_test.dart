import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/time/dates.dart';

void main() {
  test('dates read the way the design writes them', () {
    final d = DateTime(2027, 6, 22);
    expect(shortDate(d), '22 Jun 2027');
    expect(longDate(d), '22 June 2027');
    expect(weekdayDate(d), 'Tuesday 22 June 2027');
    expect(shortDate(DateTime(2026, 3, 1)), '1 Mar 2026');
  });
}
