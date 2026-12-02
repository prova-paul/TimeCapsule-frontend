import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'browser_time_zone_native.dart' if (dart.library.js_interop) 'browser_time_zone_web.dart' as impl;

/// Native apps read the device zone once before `runApp`; the browser needs nothing.
Future<void> initDeviceTimeZone() => impl.init();

/// The browser's (or phone's) IANA zone, e.g. `Asia/Dhaka`.
final browserTimeZoneProvider = Provider<String>((ref) => impl.browserTimeZone());
