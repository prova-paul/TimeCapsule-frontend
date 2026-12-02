import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// "2d 3h 4m" above a day, "1h 2m 3s" below it.
String countdownText(Duration d) {
  final days = d.inDays, hours = d.inHours % 24, minutes = d.inMinutes % 60, seconds = d.inSeconds % 60;
  if (days > 0) return '${days}d ${hours}h ${minutes}m';
  if (d.inHours > 0) return '${hours}h ${minutes}m ${seconds}s';
  if (minutes > 0) return '${minutes}m ${seconds}s';
  return '${seconds}s';
}

/// The demo's `.countdown-inline`: rose 600 13/18 with a clock; grid cards drop the clock and use 12 px.
class Countdown extends StatelessWidget {
  const Countdown({super.key, required this.remaining, this.dense = false});

  final Duration remaining;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: dense ? 12 : 13,
      height: 18 / 13,
      fontWeight: FontWeight.w600,
      color: AppColors.primaryStrong,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final text = Text('Opens in ${countdownText(remaining)}', style: style, maxLines: 1, softWrap: false, overflow: TextOverflow.fade);
    if (dense) return text;
    return Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
      const AppIcon(AppIcons.clock, size: 15, color: AppColors.primaryStrong),
      Flexible(child: text),
    ]);
  }
}
