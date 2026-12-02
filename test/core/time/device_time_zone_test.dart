import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_capsule/core/time/browser_time_zone_native.dart' as native;

/// Native apps read the device zone once at start; the rest of the app reads it synchronously.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_timezone');
  void answer(Object? Function() reply) => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (_) async => reply());

  test('the device zone is read once and served synchronously', () async {
    answer(() => 'Asia/Dhaka');
    await native.init();
    expect(native.browserTimeZone(), 'Asia/Dhaka');
  });

  test('if the device cannot say, the last known zone (or UTC) stays', () async {
    answer(() => throw PlatformException(code: 'x'));
    await native.init();
    expect(native.browserTimeZone(), 'Asia/Dhaka');
  });
}
