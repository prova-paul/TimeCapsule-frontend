import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ticks once a second for countdowns; tests override it with a fixed time.
final clockProvider = StreamProvider<DateTime>((ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()));
