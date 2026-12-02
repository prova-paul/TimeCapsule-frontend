import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Appears at 80 % of the limit (D-06); error colour at the limit.
class CharacterCounter extends StatelessWidget {
  const CharacterCounter({super.key, required this.length, required this.max, this.reserveLine = false});

  final int length;
  final int max;

  /// Keep the empty 16 px line (the demo's `.counter` under Title, Message, Full name and the AI description).
  final bool reserveLine;

  @override
  Widget build(BuildContext context) {
    if (length < max * 0.8) return reserveLine ? const SizedBox(height: 16) : const SizedBox.shrink();
    final color = length >= max ? AppColors.error : AppColors.textSecondary;
    return Text('$length / $max', style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color));
  }
}
