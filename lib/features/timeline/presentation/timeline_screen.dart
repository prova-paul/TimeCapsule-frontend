import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/capsule_card.dart';
import '../../../core/widgets/countdown.dart';
import '../../../core/widgets/decor.dart';
import '../../../core/widgets/reveal.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/timeline_repository.dart';
import 'timeline_controllers.dart';

const _categories = {'personal': 'Personal', 'celebration': 'Celebration', 'relationship': 'Relationship', 'other': 'Other'};

/// The signed-in home (spec: memory-timeline).
class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(timelineProvider);
    final prefs = ref.watch(viewPrefsProvider);
    final filters = ref.watch(timelineFiltersProvider);
    final width = MediaQuery.sizeOf(context).width;
    final pad = screenPaddingFor(width);

    return Scaffold(
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 400) ref.read(timelineProvider.notifier).loadMore();
          return false;
        },
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, 0),
              sliver: SliverToBoxAdapter(child: Reveal(child: _Banner(compact: width < compactMax))),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, AppSpacing.xl, pad, AppSpacing.lg),
              sliver: SliverToBoxAdapter(child: _Toolbar(prefs: prefs, filters: filters, counts: list.value?.counts ?? const {})),
            ),
            ...switch (list) {
              AsyncData(:final value) when value.items.isEmpty => [SliverFillRemaining(hasScrollBody: false, child: _Empty(filtered: filters.any))],
              AsyncData(:final value) => [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(pad, 0, pad, AppSpacing.xxxxl + AppSpacing.xxxl),
                    sliver: prefs.view == TimelineView.list
                        ? SliverList.separated(
                            key: const Key('timeline-list'),
                            itemCount: value.items.length,
                            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                            itemBuilder: (_, i) => Center(
                              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth), child: _Card(value.items[i])),
                            ),
                          )
                        : SliverGrid.builder(
                            key: const Key('timeline-grid'),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              // Phones keep two compact cards per row (C-19).
                              crossAxisCount: width < compactMax ? 2 : columnsFor(width),
                              mainAxisSpacing: width < compactMax ? AppSpacing.md : AppSpacing.xl,
                              crossAxisSpacing: width < compactMax ? AppSpacing.md : AppSpacing.xl,
                              mainAxisExtent: width < compactMax ? 260 : 320,
                            ),
                            itemCount: value.items.length,
                            itemBuilder: (_, i) => Reveal(index: i, child: _Card(value.items[i])),
                          ),
                  ),
                ],
              AsyncError(:final error) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.md, children: [
                        Text(messageFor(error)),
                        OutlinedButton(onPressed: () => ref.invalidate(timelineProvider), child: const Text('Retry')),
                      ]),
                    ),
                  ),
                ],
              _ => [const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))],
            },
          ],
        ),
      ),
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.prefs, required this.filters, required this.counts});

  final ViewPrefs prefs;
  final TimelineFilters filters;
  final Map<DisplayStatus, int> counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final view = ref.read(viewPrefsProvider.notifier);
    final f = ref.read(timelineFiltersProvider.notifier);
    final total = counts.values.fold(0, (a, b) => a + b);
    final shown = filters.status == null ? total : counts[filters.status] ?? 0;
    final refined = (filters.category == null ? 0 : 1) + (filters.role == null ? 0 : 1);

    Widget pill(DisplayStatus? s, String label) => ChoiceChip(
          key: Key('status-pill-${s?.name ?? 'all'}'),
          showCheckmark: false,
          selected: filters.status == s,
          onSelected: (_) => f.setStatus(s),
          label: Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.xs, children: [
            Text(label),
            Text('${s == null ? total : counts[s] ?? 0}', style: text.labelSmall!.copyWith(color: filters.status == s ? null : AppColors.textSecondary)),
          ]),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Expanded(child: Semantics(header: true, child: Text('Your capsules', style: text.headlineMedium))),
          if (counts.isNotEmpty) Text('$shown of $total', style: text.bodyMedium),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(spacing: AppSpacing.sm, children: [
            pill(null, 'All'),
            for (final s in [DisplayStatus.draft, DisplayStatus.sealed, DisplayStatus.upcoming, DisplayStatus.unlocked]) pill(s, _statusLabel(s)),
          ]),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ActionChip(
              avatar: const Icon(Icons.tune_rounded, size: AppSizes.iconDense),
              label: Text(refined == 0 ? 'Filters' : 'Filters · $refined'),
              onPressed: () => _showFilters(context),
            ),
            SegmentedButton<TimelineSort>(
              segments: const [
                ButtonSegment(value: TimelineSort.soonest, label: Text('Soonest'), tooltip: 'Opening soonest'),
                ButtonSegment(value: TimelineSort.recent, label: Text('Recent'), tooltip: 'Recently created'),
              ],
              selected: {prefs.sort},
              showSelectedIcon: false,
              onSelectionChanged: (s) => view.set(sort: s.single),
            ),
            // One toggle that offers the other view, so the phone toolbar fits one line.
            if (prefs.view == TimelineView.grid)
              IconButton(tooltip: 'List view', onPressed: () => view.set(view: TimelineView.list), icon: const Icon(Icons.view_agenda_outlined))
            else
              IconButton(tooltip: 'Grid view', onPressed: () => view.set(view: TimelineView.grid), icon: const Icon(Icons.grid_view_outlined)),
          ],
        ),
      ],
    );
  }
}

/// Category and role, in a sheet so the phone toolbar stays one line (mobile design).
Future<void> _showFilters(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Consumer(builder: (context, ref, _) {
        final text = Theme.of(context).textTheme;
        final filters = ref.watch(timelineFiltersProvider);
        final f = ref.read(timelineFiltersProvider.notifier);
        Widget chips<T>(Map<T, String> options, T selected, void Function(T) onSelected) => Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [for (final e in options.entries) ChoiceChip(label: Text(e.value), selected: selected == e.key, onSelected: (_) => onSelected(e.key))],
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.md, children: [
              Semantics(header: true, child: Text('Filters', style: text.titleLarge)),
              Text('Category', style: text.labelLarge),
              chips<String?>({null: 'All categories', ..._categories}, filters.category, f.setCategory),
              Text('Capsules', style: text.labelLarge),
              chips<CapsuleRole?>(const {null: 'Created and received', CapsuleRole.created: 'Created by me', CapsuleRole.received: 'Received'}, filters.role, f.setRole),
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
            ]),
          ),
        );
      }),
    );

String _statusLabel(DisplayStatus s) => BadgeStatus.values.byName(s.name).label;

class _Card extends ConsumerWidget {
  const _Card(this.item);

  final TimelineItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = item.displayStatus == DisplayStatus.sealed || item.displayStatus == DisplayStatus.upcoming;
    final category = item.category == 'other' && (item.customLabel?.isNotEmpty ?? false) ? item.customLabel! : _categories[item.category] ?? 'No category';
    final date = item.openingDate == null ? 'No opening date yet' : 'Opens ${MaterialLocalizations.of(context).formatShortDate(item.openingDate!)}';
    return CapsuleCard(
      title: (item.title?.isNotEmpty ?? false) ? item.title! : 'Untitled capsule',
      status: BadgeStatus.values.byName(item.displayStatus.name),
      metadata: [if (item.role == CapsuleRole.received && item.senderName == null) 'Received', category, date].join(' · '),
      sender: item.role == CapsuleRole.received ? item.senderName : null,
      countdown: waiting && item.unlockAt != null ? _LiveCountdown(item.unlockAt!) : null,
      cover: item.coverUrl == null ? null : Image.network(item.coverUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder()),
      onTap: () => context.go(item.displayStatus == DisplayStatus.draft ? '/capsules/${item.id}/edit' : '/capsules/${item.id}'),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.md,
          children: filtered
              ? [
                  const Text('No capsules match these filters.'),
                  OutlinedButton(onPressed: ref.read(timelineFiltersProvider.notifier).clear, child: const Text('Clear filters')),
                ]
              : [
                  const Text('No capsules yet.'),
                  FilledButton(onPressed: () => context.go('/capsules/new'), child: const Text('Create your first capsule')),
                ],
        ),
      );
}

/// Re-renders with the clock; never shows a negative time.
class _LiveCountdown extends ConsumerWidget {
  const _LiveCountdown(this.unlockAt);

  final DateTime unlockAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final left = unlockAt.difference(now);
    return Countdown(remaining: left.isNegative ? Duration.zero : left);
  }
}

/// Board-style hero (C-19): headline with the rose last line, illustration, Create a capsule.
class _Banner extends StatelessWidget {
  const _Banner({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.dialog)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.blush, boxShadow: AppShadows.card),
        child: SizedBox(
          height: compact ? 250 : 280,
          child: Stack(children: [
            const Positioned.fill(
              child: Align(alignment: Alignment.centerRight, child: FractionallySizedBox(widthFactor: .55, heightFactor: 1, child: SunsetScene())),
            ),
            // Fades the scene into the blush so the text stays on a plain background.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.secondary, AppColors.secondary, AppColors.secondary.withValues(alpha: 0)], stops: const [0, .45, .7]),
                ),
              ),
            ),
            Positioned(top: -30, right: -40, child: FlowerSpray(size: compact ? 120 : 170, mirror: true)),
            Padding(
              padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xxl),
              child: FractionallySizedBox(
                widthFactor: compact ? .66 : .55,
                alignment: Alignment.centerLeft,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, spacing: AppSpacing.md, children: [
                  Text.rich(
                    const TextSpan(children: [
                      TextSpan(text: 'Your memories deserve a place '),
                      TextSpan(text: 'in time.', style: TextStyle(color: AppColors.primary)),
                    ]),
                    style: (compact ? text.titleLarge : text.headlineMedium)!.copyWith(fontSize: compact ? 24 : 38, height: 1.12),
                  ),
                  Text('Capture, save and revisit your special moments.', style: compact ? text.bodySmall : text.bodyMedium),
                  FilledButton.icon(
                    onPressed: () => context.go('/capsules/new'),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Create a capsule'),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
