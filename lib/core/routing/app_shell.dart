import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/notifications/presentation/notification_bell.dart';
import '../../features/notifications/presentation/notifications_controllers.dart';
import '../../features/profile/presentation/profile_controllers.dart';
import '../../features/timeline/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/decor.dart';
import '../widgets/user_avatar.dart';

// Composes features like the router does; features still never import each other.

/// One shell for every signed-in page (C-20): the Home top bar and the floating bottom nav on the three tab pages.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  /// The demo shows the tab bar only on its three tab pages.
  bool get _tab => const {'/timeline', '/notifications', '/settings'}.contains(location);

  @override
  Widget build(BuildContext context) {
    // The mobile design at every width (PhoneColumn): only Home has the logo bar; inner pages draw their own back-arrow header.
    return _RefreshOnResume(
      // Pages are reached with go(), so there is no back stack: Android back goes Home like the header arrow,
      // and only Home lets it close the app. Web keeps the browser's own history.
      child: PopScope(
        canPop: kIsWeb || location == '/timeline',
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go('/timeline');
        },
        child: Scaffold(
        body: location == '/timeline'
            ? Column(
                children: [
                  const _TopBar(),
                  Expanded(child: child),
                ],
              )
            : child,
        extendBody: true,
        bottomNavigationBar: _tab ? _BottomNav(location: location) : null,
        ),
      ),
    );
  }
}

/// Phones keep the app alive in the background, so coming back counts as opening it (PRD §6.3):
/// fetch notifications again. Web is unchanged (it refreshes on load).
class _RefreshOnResume extends ConsumerStatefulWidget {
  const _RefreshOnResume({required this.child});

  final Widget child;

  @override
  ConsumerState<_RefreshOnResume> createState() => _RefreshOnResumeState();
}

class _RefreshOnResumeState extends ConsumerState<_RefreshOnResume> {
  late final _listener = AppLifecycleListener(
    onResume: () {
      if (kIsWeb) return;
      ref.read(unreadCountProvider.notifier).refresh();
      ref.invalidate(notificationsControllerProvider);
      _syncAlerts();
    },
    // Leaving the app right after sealing still schedules that Capsule's alert.
    onHide: () {
      if (!kIsWeb) _syncAlerts();
    },
  );

  /// Phone alerts follow the latest Capsules; the web has none (`enabled` is false there).
  void _syncAlerts() => ref.read(syncUnlockAlertsProvider)().catchError((Object _) {});

  @override
  void initState() {
    super.initState();
    _listener; // created now so it hears the first resume
    Future.microtask(_syncAlerts);
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileControllerProvider).value;
    return Material(
      color: AppColors.background.withValues(alpha: .88),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
          child: Row(
            spacing: 6,
            children: [
              const BrandLogo(),
              const Spacer(),
              const NotificationBell(),
              Tooltip(
                message: 'Profile settings',
                child: InkWell(
                  key: const Key('top-avatar'),
                  customBorder: const CircleBorder(),
                  onTap: () => context.go('/settings'),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Center(
                      child: UserAvatar(name: profile?.fullName ?? '', url: profile?.avatarUrl),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends ConsumerWidget {
  const _BottomNav({required this.location});

  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    Widget item(String label, String path, AppIcons icon, {int count = 0}) {
      final active = location.startsWith(path);
      final color = active ? AppColors.primary : AppColors.textSecondary;
      return Expanded(
        child: Semantics(
          selected: active,
          button: true,
          label: count > 0 ? '$label, $count unread' : label,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            onTap: () => context.go(path),
            child: SizedBox(
              height: 54,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Transform.translate(
                        offset: Offset(0, active ? -1 : 0),
                        child: AppIcon(icon, size: 22, color: color),
                      ),
                      Text(
                        label,
                        style: TextStyle(fontFamily: AppFonts.sans, fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w500, color: color),
                      ),
                    ],
                  ),
                  if (active)
                    Positioned(
                      bottom: 4,
                      child: Container(
                        key: const Key('nav-active-dot'),
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.all(Radius.circular(2))),
                      ),
                    ),
                  if (count > 0)
                    Positioned(
                      top: 6,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Transform.translate(
                          // left: calc(50% + 4px) in the demo
                          offset: const Offset(12, 0),
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 16),
                            height: 16,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            // A ring in the nav's white keeps the pill off the bell icon.
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.all(Radius.circular(8)),
                              boxShadow: [BoxShadow(color: AppColors.surface, spreadRadius: 2)],
                            ),
                            // Not `alignment`: inside Center that stretches the pill across the whole tab.
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                count > 99 ? '99+' : '$count',
                                style: const TextStyle(fontFamily: AppFonts.sans, fontSize: 10, height: 1, fontWeight: FontWeight.w600, color: AppColors.surface),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: Container(
        key: const Key('bottom-nav'),
        margin: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 14),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: .96),
          borderRadius: const BorderRadius.all(Radius.circular(26)),
          boxShadow: AppShadows.floating,
        ),
        child: Row(
          children: [
            item('Home', '/timeline', AppIcons.home),
            item('Notifications', '/notifications', AppIcons.bell, count: unread),
            Expanded(
              child: SizedBox(
                height: 54,
                child: OverflowBox(
                  maxHeight: 120,
                  child: Transform.translate(
                    offset: const Offset(0, -14),
                    child: Semantics(
                      label: 'New capsule',
                      button: true,
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: () => context.go('/capsules/new'),
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          // 5 px page-colour ring around a glowing rose circle (the demo's `.plus`).
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.background),
                            alignment: Alignment.center,
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.rose, boxShadow: AppShadows.glow),
                              child: const Center(child: AppIcon(AppIcons.plus, size: 26, color: AppColors.surface)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            item('Profile', '/settings', AppIcons.user),
          ],
        ),
      ),
    );
  }
}
