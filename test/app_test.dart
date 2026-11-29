import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/api/session.dart';
import 'package:time_capsule/main.dart';

class _SignedOut implements SessionApi {
  @override
  Future<String?> refresh() async => null;

  @override
  Future<void> logout() async {}
}

void main() {
  testWidgets('Landing shows the product name TimeCapsule', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [sessionApiProvider.overrideWithValue(_SignedOut())], child: const TimeCapsuleApp()));
    await tester.pumpAndSettle();

    expect(find.text('TimeCapsule'), findsOneWidget);
  });
}
