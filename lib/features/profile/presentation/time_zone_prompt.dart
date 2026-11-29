import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import 'profile_controllers.dart';

/// App-wide banner: "Your device is in {zone}. Update your time zone?" (spec: Home Time Zone mismatch prompt).
class TimeZonePrompt extends ConsumerWidget {
  const TimeZonePrompt({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zone = ref.watch(timeZonePromptProvider).value;
    if (zone == null) return child;
    final controller = ref.read(timeZonePromptProvider.notifier);
    return Column(
      children: [
        Material(
          color: AppColors.warningContainer,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Your device is in $zone. Update your time zone?',
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.onWarningContainer),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(onPressed: controller.dismiss, child: const Text('Not now')),
                      TextButton(onPressed: () => controller.accept(zone), child: const Text('Update')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
