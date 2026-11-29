import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/main.dart';

void main() {
  testWidgets('Landing shows the product name TimeCapsule', (tester) async {
    await tester.pumpWidget(const TimeCapsuleApp());

    expect(find.text('TimeCapsule'), findsOneWidget);
  });
}
