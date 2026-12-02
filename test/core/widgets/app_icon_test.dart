import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/widgets/app_icon.dart';

void main() {
  Rect bounds(String d) => parseSvgPath(d).getBounds();

  test('absolute, relative and implicit repeated commands', () {
    expect(bounds('M5 12h14M13 6l6 6-6 6'), const Rect.fromLTRB(5, 6, 19, 18));
    expect(bounds('M4 11l8-7 8 7v9h-5v-6H9v6H4z'), const Rect.fromLTRB(4, 4, 20, 20));
  });

  test('arcs and smooth curves stay inside the 24 px box', () {
    final lock = bounds('M7 10V7a5 5 0 0 1 10 0v3'); // shackle: half circle of radius 5 above y = 7
    expect(lock.top, closeTo(2, .01));
    expect(lock.left, 7);
    expect(lock.right, 17);
    final glass = bounds('M8 3c0 5 8 5 8 9s-8 4-8 9');
    expect(glass.top, 3);
    expect(glass.bottom, 21);
  });

  test('quadratic and smooth quadratic curves', () {
    // getBounds includes control points: Q's is (50, 200); T reflects it through (100, 0) to (150, -200).
    final b = bounds('M0 0 Q50 200 100 0 T200 0');
    expect(b, const Rect.fromLTRB(0, -200, 200, 200));
  });

  test('every icon parses to something inside the viewBox', () {
    for (final i in AppIcons.values) {
      final b = i.path.getBounds();
      expect(b.isEmpty, isFalse, reason: i.name);
      expect(const Rect.fromLTRB(0, 0, 24, 24).inflate(.01).contains(b.topLeft) && const Rect.fromLTRB(0, 0, 24, 24).inflate(.01).contains(b.bottomRight), isTrue, reason: '${i.name} $b');
    }
  });
}
