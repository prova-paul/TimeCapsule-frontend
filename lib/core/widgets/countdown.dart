import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// "2d 3h 4m" above a day, "1h 2m 3s" below it.
String countdownText(Duration d) {
  final days = d.inDays, hours = d.inHours % 24, minutes = d.inMinutes % 60, seconds = d.inSeconds % 60;
  if (days > 0) return '${days}d ${hours}h ${minutes}m';
  if (d.inHours > 0) return '${hours}h ${minutes}m ${seconds}s';
  if (minutes > 0) return '${minutes}m ${seconds}s';
  return '${seconds}s';
}

/// Display shell; the ticking source (server-time offset) arrives with Capsule Details.
class Countdown extends StatelessWidget {
  const Countdown({super.key, required this.remaining});

  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        const ExcludeSemantics(child: Icon(Icons.schedule_rounded, size: AppSizes.iconDense)),
        Flexible(child: Text('Opens in ${countdownText(remaining)}', style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}
