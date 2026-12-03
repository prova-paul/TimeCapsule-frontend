import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import 'notifications_controllers.dart';

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadCountProvider).value ?? 0;
    return Semantics(
      label: 'Notifications, $count unread',
      button: true,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => context.go('/notifications'),
        child: SizedBox.square(
          dimension: 44,
          child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            const AppIcon(AppIcons.bell, size: 22, color: AppColors.heading),
            // The demo's `.dot-badge`, ringed in the page colour.
            if (count > 0)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.all(Radius.circular(9)),
                    boxShadow: [BoxShadow(color: AppColors.background, spreadRadius: 2)],
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(count > 99 ? '99+' : '$count', style: const TextStyle(fontFamily: AppFonts.sans, fontSize: 11, height: 1, fontWeight: FontWeight.w600, color: AppColors.surface)),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
