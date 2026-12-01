import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/notifications/presentation/notification_bell.dart';
import '../../features/notifications/presentation/notifications_controllers.dart';
import '../../features/profile/presentation/profile_controllers.dart';
import '../theme/app_theme.dart';
import '../theme/breakpoints.dart';
import '../widgets/user_avatar.dart';

// Composes features like the router does; features still never import each other.

typedef _Dest = ({String label, String path, IconData icon});

const _destinations = <_Dest>[
  (label: 'Home', path: '/timeline', icon: Icons.home_rounded),
  (label: 'Notifications', path: '/notifications', icon: Icons.notifications_rounded),
  (label: 'Profile', path: '/settings', icon: Icons.person_rounded),
];

/// One shell for every signed-in page (C-14, C-20): Midnight side rail at ≥ 1024 px,
/// otherwise a top bar and a floating bottom nav; editing hides the bottom nav.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  bool get _editing => location == '/capsules/new' || location.endsWith('/edit');

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= expandedMin;
    final body = Column(children: [const _TopBar(), Expanded(child: child)]);
    if (wide) {
      return Scaffold(body: Row(children: [_SideRail(location: location), Expanded(child: body)]));
    }
    return Scaffold(
      body: body,
      extendBody: true,
      bottomNavigationBar: _editing ? null : _BottomNav(location: location),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileControllerProvider).value;
    final wide = MediaQuery.sizeOf(context).width >= expandedMin;
    return Material(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          child: Row(children: [
            if (!wide) const _Logo(onDark: false),
            const Spacer(),
            if (wide) IconButton(tooltip: 'Timeline', onPressed: () => context.go('/timeline'), icon: const Icon(Icons.home_rounded)),
            const NotificationBell(),
            Tooltip(
              message: 'Profile settings',
              child: InkWell(
                key: const Key('top-avatar'),
                customBorder: const CircleBorder(),
                onTap: () => context.go('/settings'),
                child: SizedBox.square(
                  dimension: AppSizes.target,
                  child: Center(child: UserAvatar(name: profile?.fullName ?? '', url: profile?.avatarUrl)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.onDark});

  final bool onDark;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'TimeCapsule',
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.sm, children: [
          Icon(Icons.hourglass_bottom_rounded, color: onDark ? AppColors.petal : AppColors.primary),
          Text('TimeCapsule', style: Theme.of(context).textTheme.titleLarge!.copyWith(color: onDark ? AppColors.surface : AppColors.heading)),
        ]),
      );
}

class _SideRail extends ConsumerWidget {
  const _SideRail({required this.location});

  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    return Container(
      key: const Key('side-rail'),
      width: 232,
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.midnight, AppColors.midnightRaised]),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xxl, AppSpacing.lg, AppSpacing.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Center(child: _Logo(onDark: true)),
        const SizedBox(height: AppSpacing.xxl),
        for (final d in _destinations)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: _RailItem(dest: d, active: location.startsWith(d.path), count: d.path == '/notifications' ? unread : 0),
          ),
        const Spacer(),
        ExcludeSemantics(
          child: Text('A little piece of today, for tomorrow.',
              textAlign: TextAlign.center, style: scriptTextStyle.copyWith(color: AppColors.petal)),
        ),
      ]),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.dest, required this.active, required this.count});

  final _Dest dest;
  final bool active;
  final int count;

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.labelLarge!.copyWith(color: active ? AppColors.surface : AppColors.starlight);
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
          onTap: () => context.go(dest.path),
          child: AnimatedContainer(
            duration: AppDurations.fast,
            curve: AppCurves.standard,
            constraints: const BoxConstraints(minHeight: AppSizes.target),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: active ? AppGradients.rose : null,
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
            ),
            child: Row(spacing: AppSpacing.md, children: [
              ExcludeSemantics(child: Icon(dest.icon, size: AppSizes.iconDense, color: label.color)),
              Expanded(child: Text(dest.label, style: label)),
              if (count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  decoration: const ShapeDecoration(shape: StadiumBorder(), color: AppColors.primary),
                  child: Text('$count', style: label.copyWith(color: AppColors.surface)),
                ),
            ]),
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
    Widget item(String label, String path, IconData icon, IconData activeIcon, {int count = 0}) {
      // A Capsule opened from the Timeline still belongs to Home.
      final active = location.startsWith(path) || (path == '/timeline' && location.startsWith('/capsules/'));
      final color = active ? AppColors.primaryStrong : AppColors.textSecondary;
      return Expanded(
        child: Semantics(
          selected: active,
          button: true,
          child: InkWell(
            onTap: () => context.go(path),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, spacing: 2, children: [
                ExcludeSemantics(child: Badge(label: Text('$count'), isLabelVisible: count > 0, child: Icon(active ? activeIcon : icon, color: color))),
                Text(label, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color)),
                AnimatedContainer(
                  key: active ? const Key('nav-active-dot') : null,
                  duration: AppDurations.fast,
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: active ? AppColors.primaryStrong : Colors.transparent),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: Container(
        key: const Key('bottom-nav'),
        margin: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog)),
          boxShadow: AppShadows.raised,
        ),
        child: Row(children: [
          item('Home', '/timeline', Icons.home_outlined, Icons.home_rounded),
          item('Notifications', '/notifications', Icons.notifications_none_rounded, Icons.notifications_rounded, count: unread),
          Expanded(
            child: Center(
              heightFactor: 1,
              child: Semantics(
                label: 'New capsule',
                button: true,
                excludeSemantics: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => context.go('/capsules/new'),
                    child: Ink(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.rose, boxShadow: AppShadows.raised),
                      child: const Icon(Icons.add_rounded, color: AppColors.surface),
                    ),
                  ),
                ),
              ),
            ),
          ),
          item('Profile', '/settings', Icons.person_outline_rounded, Icons.person_rounded),
        ]),
      ),
    );
  }
}
