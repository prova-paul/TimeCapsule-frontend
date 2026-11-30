import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';

/// The device clock; tests swap it for a wrong one.
final deviceNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Asks the API for its clock (`GET /server-time`).
final serverTimeSourceProvider = Provider<Future<DateTime> Function()>((ref) => () async {
      final res = await ref.read(dioProvider).get<Map<String, dynamic>>('/server-time');
      return DateTime.parse(res.data!['now'] as String);
    });

/// offset = serverNow − deviceNow, read once on load (spec: Countdown from a server-time offset).
/// shortcut: ignores request latency (well under a second), add half the round trip if countdowns need sub-second accuracy.
final serverOffsetProvider = FutureProvider<Duration>((ref) async {
  final device = ref.read(deviceNowProvider);
  try {
    return (await ref.read(serverTimeSourceProvider)()).difference(device());
  } catch (_) {
    return Duration.zero; // offline: fall back to the device clock; the server still decides access
  }
});

/// Server-corrected time, once a second.
final clockProvider = StreamProvider<DateTime>((ref) async* {
  final offset = await ref.watch(serverOffsetProvider.future);
  final device = ref.read(deviceNowProvider);
  yield device().add(offset);
  yield* Stream.periodic(const Duration(seconds: 1), (_) => device().add(offset));
});
