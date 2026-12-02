import 'package:flutter_timezone/flutter_timezone.dart';

String _zone = 'UTC';

/// Reads the device's IANA zone once at app start (`main`); a failure keeps the last known zone.
Future<void> init() async {
  try {
    _zone = (await FlutterTimezone.getLocalTimezone()).identifier;
  } catch (_) {}
}

String browserTimeZone() => _zone;
