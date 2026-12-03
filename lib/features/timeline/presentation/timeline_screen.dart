import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/dates.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/phone_column.dart';
import '../../../core/widgets/art.dart';
import '../../../core/widgets/capsule_card.dart';
import '../../../core/widgets/countdown.dart';
import '../../../core/widgets/decor.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/timeline_repository.dart';
import '../providers.dart';
import 'timeline_controllers.dart';
import 'unlock_ceremony.dart';

const _categories = {'personal': 'Personal', 'celebration': 'Celebration', 'relationship': 'Relationship', 'other': 'Other'};

/// The signed-in home (spec: memory-timeline).
class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key, this.unlockedId});

  /// From a tapped unlock alert: play the unlock animation for this Capsule.
  final String? unlockedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(timelineProvider);
    final prefs = ref.watch(viewPrefsProvider);
    final filters = ref.watch(timelineFiltersProvider);
    final width = MediaQuery.sizeOf(context).width;
    final pad = screenPaddingFor(width);

    return Scaffold(
      body: _UnlockTrigger(
        unlockedId: unlockedId,
        child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 400) ref.read(timelineProvider.notifier).loadMore();
          return false;
        },
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 6, pad, 0),
              sliver: SliverToBoxAdapter(
                child: Reveal(child: _Banner(compact: width < compactMax)),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 22, pad, 0),
              sliver: SliverToBoxAdapter(
                child: _Toolbar(prefs: prefs, filters: filters, counts: list.value?.counts ?? const {}),
              ),
            ),
            ...switch (list) {
              AsyncData(:final value) when value.items.isEmpty => [SliverFillRemaining(hasScrollBody: false, child: _Empty(filtered: filters.any))],
              AsyncData(:final value) => [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, bottomNavRoom(context)),
                  sliver: prefs.view == TimelineView.list
                      ? SliverList.separated(
                          key: const Key('timeline-list'),
                          itemCount: value.items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
                              child: _Card(value.items[i], horizontal: true),
                            ),
                          ),
                        )
                      // Two cards per row, each row as tall as its taller card (the demo's CSS grid), not a fixed height.
                      : SliverList.separated(
                          key: const Key('timeline-grid'),
                          itemCount: (value.items.length + 1) ~/ 2,
                          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                          itemBuilder: (_, row) => IntrinsicHeight(
                            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.md, children: [
                              for (final i in [row * 2, row * 2 + 1])
                                Expanded(
                                  child: i < value.items.length ? Reveal(index: i, child: _Card(value.items[i], dense: true)) : const SizedBox.shrink(),
                                ),
                            ]),
                          ),
                        ),
                ),
              ],
              AsyncError(:final error) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.md,
                      children: [
                        Text(messageFor(error)),
                        OutlinedButton(onPressed: () => ref.invalidate(timelineProvider), child: const Text('Retry')),
                      ],
                    ),
                  ),
                ),
              ],
              _ => [const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))],
            },
          ],
        ),
      ),
      ),
    );
  }
}

/// Plays the unlock animation once Home knows which Capsules are ready to open: the one a tapped alert
/// named, or else the newest one this device has not played yet (once each).
class _UnlockTrigger extends ConsumerStatefulWidget {
  const _UnlockTrigger({required this.unlockedId, required this.child});

  final String? unlockedId;
  final Widget child;

  @override
  ConsumerState<_UnlockTrigger> createState() => _UnlockTriggerState();
}

class _UnlockTriggerState extends ConsumerState<_UnlockTrigger> {
  var _played = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(readyCapsulesProvider, (_, next) => _maybePlay(next.value), fireImmediately: true);
  }

  void _maybePlay(List<TimelineItem>? ready) {
    if (_played || ready == null) return;
    final seen = ref.read(unlockSeenStoreProvider);
    final item = widget.unlockedId != null
        ? ready.where((i) => i.id == widget.unlockedId).firstOrNull
        : ready.where((i) => !seen.seen(i.id)).firstOrNull;
    if (item == null) return;
    _played = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _play(item, seen));
  }

  Future<void> _play(TimelineItem item, UnlockSeenStore seen) async {
    if (!mounted) return;
    final yes = await showUnlockCeremony(
      context,
      title: (item.title?.isNotEmpty ?? false) ? item.title! : 'Untitled capsule',
      sealedAt: item.sealedAt,
      cover: item.coverUrl == null ? const CoverPlaceholder() : Image.network(item.coverUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder()),
    );
    seen.markSeen(item.id);
    if (yes && mounted) context.go('/capsules/${item.id}?from=unlock');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.prefs, required this.filters, required this.counts});

  final ViewPrefs prefs;
  final TimelineFilters filters;
  final Map<DisplayStatus, int> counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.read(viewPrefsProvider.notifier);
    final f = ref.read(timelineFiltersProvider.notifier);
    final total = counts.values.fold(0, (a, b) => a + b);
    final shown = filters.status == null ? total : counts[filters.status] ?? 0;
    final refined = (filters.category == null ? 0 : 1) + (filters.role == null ? 0 : 1);

    Widget pill(DisplayStatus? s, String label) {
      final on = filters.status == s;
      return Pill(
        key: Key('status-pill-${s?.name ?? 'all'}'),
        selected: on,
        outlined: true,
        onTap: () => f.setStatus(s),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Text(label),
            Opacity(opacity: .7, child: Text('${s == null ? total : counts[s] ?? 0}', style: const TextStyle(fontSize: 11))),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Semantics(header: true, child: Text('Your capsules', style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 21))),
            ),
            if (counts.isNotEmpty) Semantics(liveRegion: true, child: Text('$shown of $total', style: helpTextStyle)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // Bleeds to the screen edges like the demo's `.filters` strip.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              pill(null, 'All'),
              for (final s in [DisplayStatus.draft, DisplayStatus.sealed, DisplayStatus.upcoming, DisplayStatus.unlocked]) pill(s, _statusLabel(s)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // One line, space-between like the demo's `.tools`; Filters gives way when space is short, as the demo's flex item does.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          children: [
            Flexible(
              child: Pill(
                outlined: true,
                onTap: () => _showFilters(context),
                // Scales down a touch rather than cutting the word when the row is a few px short.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [const AppIcon(AppIcons.filter, size: 16), Text(refined == 0 ? 'Filters' : 'Filters · $refined')],
                  ),
                ),
              ),
            ),
            Segmented<TimelineSort>(
              label: 'Sort',
              selected: prefs.sort,
              onChanged: (s) => view.set(sort: s),
              options: const [
                (value: TimelineSort.soonest, tooltip: 'Opening soonest', child: Text('Soonest')),
                (value: TimelineSort.recent, tooltip: 'Recently created', child: Text('Recent')),
              ],
            ),
            Segmented<TimelineView>(
              label: 'View',
              padding: 12.5,
              selected: prefs.view,
              onChanged: (v) => view.set(view: v),
              options: const [
                (value: TimelineView.grid, tooltip: 'Grid view', child: AppIcon(AppIcons.grid, size: 16)),
                (value: TimelineView.list, tooltip: 'List view', child: AppIcon(AppIcons.list, size: 16)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

/// The demo's `.chip`; [outlined] is the white Timeline variant with a plum100 hairline.
class Pill extends StatelessWidget {
  const Pill({super.key, required this.child, required this.onTap, this.selected = false, this.outlined = false});

  final Widget child;
  final VoidCallback onTap;
  final bool selected;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.surface : AppColors.text;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          // 38 px like the demo; the hairline is drawn on top (the demo's inset shadow) so it adds no size.
          child: AnimatedContainer(
            duration: AppDurations.fast,
            curve: AppCurves.standard,
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 9),
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: selected ? null : (outlined ? AppColors.surface : AppColors.secondary),
              gradient: selected ? AppGradients.rose : null,
              shadows: selected ? AppShadows.chip : null,
            ),
            foregroundDecoration: selected || !outlined
                ? null
                : const ShapeDecoration(
                    shape: StadiumBorder(side: BorderSide(color: AppColors.divider)),
                  ),
            child: IconTheme.merge(
              data: IconThemeData(color: fg),
              child: DefaultTextStyle(
                style: TextStyle(fontFamily: AppFonts.sans, fontSize: 13, height: 20 / 13, fontWeight: FontWeight.w500, color: fg),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The demo's `.seg`: white pill with a plum100 hairline; the selected option is rose50 with rose700 text.
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.label, required this.options, required this.selected, required this.onChanged, this.padding = 14});

  final String label;
  final List<({T value, String tooltip, Widget child})> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Side padding of each option (the demo's 14; its icon-only view toggle renders at 12.5).
  final double padding;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: const ShapeDecoration(color: AppColors.surface, shape: StadiumBorder()),
      foregroundDecoration: const ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          for (final o in options)
            Tooltip(
              message: o.tooltip,
              child: Semantics(
                button: true,
                selected: o.value == selected,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onChanged(o.value),
                    child: AnimatedContainer(
                      duration: AppDurations.fast,
                      constraints: const BoxConstraints(minHeight: 36),
                      padding: EdgeInsets.symmetric(horizontal: padding),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(shape: const StadiumBorder(), color: o.value == selected ? AppColors.secondary : null),
                      child: IconTheme.merge(
                        data: IconThemeData(color: o.value == selected ? AppColors.primaryStrong : AppColors.textSecondary),
                        child: DefaultTextStyle(
                          style: TextStyle(
                            fontFamily: AppFonts.sans,
                            fontSize: 13,
                            height: 1,
                            fontWeight: FontWeight.w500,
                            color: o.value == selected ? AppColors.primaryStrong : AppColors.textSecondary,
                          ),
                          child: o.child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Category and role in a bottom sheet (the demo's `#sheet`).
Future<void> _showFilters(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => Consumer(
    builder: (context, ref, _) {
      final filters = ref.watch(timelineFiltersProvider);
      final f = ref.read(timelineFiltersProvider.notifier);
      Widget chips<T>(Map<T, String> options, T selected, void Function(T) onSelected) => Wrap(
        spacing: AppSpacing.sm,
        children: [for (final e in options.entries) Pill(selected: selected == e.key, onTap: () => onSelected(e.key), child: Text(e.value))],
      );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text('Filters', style: Theme.of(context).textTheme.titleLarge)),
              const SizedBox(height: AppSpacing.lg),
              Text('Category', style: fieldLabelStyle),
              const SizedBox(height: 10),
              chips<String?>({null: 'All', ..._categories}, filters.category, f.setCategory),
              const SizedBox(height: 20),
              Text('Role', style: fieldLabelStyle),
              const SizedBox(height: 10),
              chips<CapsuleRole?>(
                const {null: 'Created and received', CapsuleRole.created: 'Created by me', CapsuleRole.received: 'Received'},
                filters.role,
                f.setRole,
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Show capsules')),
            ],
          ),
        ),
      );
    },
  ),
);

String _statusLabel(DisplayStatus s) => BadgeStatus.values.byName(s.name).label;

class _Card extends ConsumerWidget {
  const _Card(this.item, {this.dense = false, this.horizontal = false});

  final TimelineItem item;
  final bool dense;
  final bool horizontal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = item.displayStatus == DisplayStatus.sealed || item.displayStatus == DisplayStatus.upcoming;
    final category = item.category == 'other' && (item.customLabel?.isNotEmpty ?? false) ? item.customLabel! : _categories[item.category];
    final opened = item.displayStatus == DisplayStatus.unlocked;
    final date = item.openingDate == null ? 'No date yet' : '${opened ? 'Opened' : 'Opens'} ${shortDate(item.openingDate!)}${item.openingTime == null ? '' : ', ${item.openingTime}'}';
    return CapsuleCard(
      title: (item.title?.isNotEmpty ?? false) ? item.title! : 'Untitled capsule',
      status: BadgeStatus.values.byName(item.displayStatus.name),
      category: category,
      date: date,
      dense: dense,
      horizontal: horizontal,
      sender: item.role == CapsuleRole.received ? item.senderName : null,
      ready: item.readyToOpen,
      countdown: waiting && item.unlockAt != null ? _LiveCountdown(item.unlockAt!, dense: dense && !horizontal) : null,
      cover: item.coverUrl == null ? null : Image.network(item.coverUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder()),
      onTap: () => context.go(item.displayStatus == DisplayStatus.draft ? '/capsules/${item.id}/edit' : '/capsules/${item.id}'),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: EdgeInsets.fromLTRB(12, 40, 12, bottomNavRoom(context)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HourglassMark(color: AppArt.petalDeep, height: 58),
        const SizedBox(height: AppSpacing.lg),
        Text(
          filtered ? 'No capsules match these filters.' : 'No capsules yet.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium!.copyWith(fontSize: 19),
        ),
        const SizedBox(height: 6),
        Text(
          filtered ? 'Try another status or category.' : 'Write your first letter to the future.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        filtered
            ? FilledButton(onPressed: ref.read(timelineFiltersProvider.notifier).clear, child: const Text('Clear filters'))
            : FilledButton(onPressed: () => context.go('/capsules/new'), child: const Text('Create your first capsule')),
      ],
    ),
  );
}

/// Re-renders with the clock; never shows a negative time.
class _LiveCountdown extends ConsumerWidget {
  const _LiveCountdown(this.unlockAt, {this.dense = false});

  final DateTime unlockAt;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final left = unlockAt.difference(now);
    return Countdown(remaining: left.isNegative ? Duration.zero : left, dense: dense);
  }
}

/// The demo's `.banner`: sun-hat scene on the right, faded into blush behind the text.
class _Banner extends StatelessWidget {
  const _Banner({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(24)), boxShadow: AppShadows.card),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 228 : 280),
          child: Stack(
            children: [
              const Positioned.fill(
                child: DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.blush)),
              ),
              const Positioned.fill(
                child: FractionallySizedBox(alignment: Alignment.centerRight, widthFactor: .7, child: HatScene()),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.bannerFade,
                        AppColors.bannerFade,
                        AppColors.bannerFade.withValues(alpha: .8),
                        AppColors.bannerFade.withValues(alpha: 0),
                      ],
                      stops: const [0, .3, .48, .72],
                    ),
                  ),
                ),
              ),
              Positioned(top: -40, right: -40, child: FlowerSpray(size: compact ? 120 : 170, mirror: true)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 18 : AppSpacing.xxl, vertical: compact ? 22 : AppSpacing.xxl),
                child: FractionallySizedBox(
                  widthFactor: compact ? .64 : .55,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: 'Your memories deserve a place\n'),
                            TextSpan(
                              text: 'in time.',
                              style: TextStyle(color: AppColors.primary),
                            ),
                          ],
                        ),
                        style: text.titleLarge!.copyWith(fontSize: compact ? 25 : 38, height: compact ? 30 / 25 : 1.12, letterSpacing: -.4),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('Capture, save and revisit your special moments.', style: text.bodyMedium!.copyWith(fontSize: 13, height: 19 / 13)),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: AppButtonStyles.small,
                        onPressed: () => context.go('/capsules/new'),
                        iconAlignment: IconAlignment.end,
                        icon: const AppIcon(AppIcons.arrow, size: 18, color: AppColors.surface),
                        label: const Text('Create a capsule'),
                      ),
                    ],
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
