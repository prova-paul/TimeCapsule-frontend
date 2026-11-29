import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'browser_time_zone_stub.dart' if (dart.library.js_interop) 'browser_time_zone_web.dart' as impl;

/// The browser's IANA zone, e.g. `Asia/Dhaka`.
final browserTimeZoneProvider = Provider<String>((ref) => impl.browserTimeZone());
