import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Appears at 80 % of the limit (D-06); error colour at the limit.
class CharacterCounter extends StatelessWidget {
  const CharacterCounter({super.key, required this.length, required this.max});

  final int length;
  final int max;

  @override
  Widget build(BuildContext context) {
    if (length < max * 0.8) return const SizedBox.shrink();
    final color = length >= max ? AppColors.error : AppColors.textSecondary;
    return Text('$length / $max', style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color));
  }
}
