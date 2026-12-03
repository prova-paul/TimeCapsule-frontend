import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/dates.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/capsule_card.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/countdown.dart';
import '../../../core/widgets/decor.dart';
import '../../../core/widgets/invite_message.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/capsule_details_repository.dart';
import '../providers.dart';

/// Capsule Details (spec: Capsule Details views). Locked: metadata and the Countdown only.
class CapsuleDetailsScreen extends ConsumerWidget {
  const CapsuleDetailsScreen({super.key, required this.id, this.afterUnlock = false});

  final String id;

  /// Arrived from Home's unlock animation, so the dawn intro would play a second reveal.
  final bool afterUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: switch (ref.watch(capsuleDetailsProvider(id))) {
        AsyncData(:final value) when !value.sealed => _ToEditor(id: id),
        AsyncData(:final value) when value.unlocked => _Unlocked(details: value, dawn: !afterUnlock),
        AsyncData(:final value) => _Locked(details: value),
        AsyncError(:final error) => Center(child: Text(messageFor(error))),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// A Draft opened here belongs in the editor.
class _ToEditor extends StatelessWidget {
  const _ToEditor({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) context.go('/capsules/$id/edit');
    });
    return const SizedBox.shrink();
  }
}

class _Locked extends ConsumerStatefulWidget {
  const _Locked({required this.details});

  final CapsuleDetails details;

  @override
  ConsumerState<_Locked> createState() => _LockedState();
}

class _LockedState extends ConsumerState<_Locked> {
  var _reloaded = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.details;
    final text = Theme.of(context).textTheme;
    final dates = MaterialLocalizations.of(context);
    final now = ref.watch(clockProvider).value;
    final left = d.unlockAt == null || now == null ? null : d.unlockAt!.difference(now);

    // At zero, reload once and let the server decide (spec: Countdown from a server-time offset).
    if (left != null && left <= Duration.zero && !d.unlocked && !_reloaded) {
      _reloaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.invalidate(capsuleDetailsProvider(d.id)));
    }

    final local = d.unlockAt?.toLocal();
    final recipient = d.recipientIsSelf ? 'You' : d.recipientName == null ? null : '${d.recipientName}${d.recipientEmail == null ? '' : ' (${d.recipientEmail})'}';
    final time = local == null ? '' : dates.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: true);
    final facts = [
      if (recipient != null) ('For', recipient),
      if (local != null) ('Opens', '${weekdayDate(local)}, ${local.timeZoneName}'),
      if (_categoryLabel(d) case final category?) ('Category', category),
    ];
    final white = text.bodyLarge!.copyWith(color: AppColors.surface, height: 24 / 15, fontSize: 15);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: [
            // Midnight hero (C-03) from the top edge: glowing hourglass, title, local date, Days : Hours : Mins (C-15).
            Container(
              key: const Key('locked-hero'),
              clipBehavior: Clip.hardEdge,
              padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 10, 18, 34),
              decoration: const BoxDecoration(gradient: AppGradients.night, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const _Back(color: AppColors.surface),
                  const StatusBadge(status: BadgeStatus.upcoming, label: 'Locked', icon: AppIcons.lock),
                ]),
                const SizedBox(height: 8),
                const GlowingHourglass(size: 150),
                const SizedBox(height: 14),
                Semantics(
                  header: true,
                  child: Text((d.title?.isNotEmpty ?? false) ? d.title! : 'Untitled capsule',
                      textAlign: TextAlign.center, style: text.headlineMedium!.copyWith(color: AppColors.surface, fontSize: 26, height: 32 / 26)),
                ),
                if (local != null) ...[
                  const SizedBox(height: 4),
                  Text('Opens on ${longDate(local)}, $time', textAlign: TextAlign.center, style: white.copyWith(color: AppColors.starlight, fontSize: 13, height: 24 / 13)),
                ],
                const SizedBox(height: 18),
                if (left != null) ...[
                  Text('Your capsule will open in', textAlign: TextAlign.center, style: white),
                  const SizedBox(height: 4),
                  Semantics(
                    container: true,
                    label: 'Opens in ${countdownText(left.isNegative ? Duration.zero : left)}',
                    excludeSemantics: true,
                    child: _Tiles(left.isNegative ? Duration.zero : left),
                  ),
                  const SizedBox(height: 16),
                ],
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('Until then, keep dreaming…', textAlign: TextAlign.center, style: scriptTextStyle.copyWith(color: AppColors.petal, fontSize: 19, height: 24 / 19)),
                  Text.rich(heartSpan(18)),
                ]),
              ]),
            ),
            Container(
              key: const Key('locked-info'),
              margin: const EdgeInsets.all(AppSpacing.lg),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.card),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.md, children: [
                // The demo's `dl`: labels as wide as the widest, 8 px between rows, 16 px between columns.
                if (facts.isNotEmpty)
                  Table(
                    columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
                    children: [
                      for (final (i, (label, value)) in facts.indexed)
                        TableRow(children: [
                          Padding(
                            padding: EdgeInsets.only(right: AppSpacing.lg, bottom: i == facts.length - 1 ? 0 : AppSpacing.sm),
                            child: Text(label, style: text.bodyMedium!.copyWith(color: AppColors.textSecondary, height: 24 / 14)),
                          ),
                          Text(value, style: text.bodyMedium!.copyWith(color: AppColors.heading, fontWeight: FontWeight.w500, height: 24 / 14)),
                        ]),
                    ],
                  ),
                Text('The message and photos stay hidden until the day. Not even you can open it early.', style: helpTextStyle),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (d.coverUrl != null)
                  ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
                    child: AspectRatio(
                      aspectRatio: AppSizes.coverAspect,
                      child: Image.network(d.coverUrl!, fit: BoxFit.cover, semanticLabel: 'Cover image', errorBuilder: (_, _, _) => const CoverPlaceholder()),
                    ),
                  ),
                // Reopen later (spec: Invite Message after sealing); never for a Self-addressed Capsule.
                if (d.isOwner && !d.recipientIsSelf && d.recipientName != null && d.recipientEmail != null)
                  TextButton(
                    onPressed: () => showInviteDialog(context, ref, recipientName: d.recipientName!, recipientEmail: d.recipientEmail!, ownerName: d.ownerName ?? ''),
                    child: Text('Let ${d.recipientName} know'),
                  ),
                if (d.isOwner) _DeleteAction(details: d),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Capsule Details – Unlocked: the Message in the reading style, read-only.
class _Unlocked extends ConsumerStatefulWidget {
  const _Unlocked({required this.details, this.dawn = true});

  final CapsuleDetails details;
  final bool dawn;

  @override
  ConsumerState<_Unlocked> createState() => _UnlockedState();
}

class _UnlockedState extends ConsumerState<_Unlocked> with SingleTickerProviderStateMixin {
  // First open: night to dawn in 1.2 s, then the letter (C-16); none under reduced motion.
  late final _dawn = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  final _photos = GlobalKey();
  var _showDawn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.dawn && !_dawn.isAnimating && !_dawn.isCompleted && !MediaQuery.disableAnimationsOf(context)) {
      _showDawn = true;
      _dawn.forward().whenComplete(() {
        if (mounted) setState(() => _showDawn = false);
      });
    }
  }

  @override
  void dispose() {
    _dawn.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Best effort: a failed report never blocks reading.
    ref.read(capsuleDetailsRepositoryProvider).markOpened(widget.details.id).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.details;
    final text = Theme.of(context).textTheme;
    final title = (d.title?.isNotEmpty ?? false) ? d.title! : 'Untitled capsule';
    final memories = [?d.coverUrl, for (final p in d.photos) p.url].take(3).toList();
    final captions = d.photos.any((p) => p.caption?.isNotEmpty ?? false);
    final page = Center(
      child: ConstrainedBox(
        key: const Key('reading-column'),
        constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
        child: CustomScrollView(slivers: [
          // Blush hero from the top edge: letter, polaroids, "Explore your memories".
          SliverToBoxAdapter(
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppGradients.blush),
              child: ClipRect(
                child: Stack(children: [
                  const Positioned(right: -60, top: 10, child: FlowerSpray(size: 170, mirror: true)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(AppSpacing.lg, MediaQuery.paddingOf(context).top + 10, AppSpacing.lg, 28),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Transform.translate(offset: const Offset(-10, 0), child: const _Back(color: AppColors.heading)),
                        const StatusBadge(status: BadgeStatus.unlocked),
                      ]),
                      const SizedBox(height: 6),
                      Semantics(
                        header: true,
                        child: Text(
                          [title, if (d.openingDate != null) 'opened ${longDate(d.openingDate!)}'].join(' · '),
                          textAlign: TextAlign.center,
                          style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w500, color: AppColors.primaryStrong),
                        ),
                      ),
                      const SizedBox(height: 14),
                      DecoratedBox(
                        key: const Key('letter-card'),
                        decoration: const BoxDecoration(color: AppArt.paper, borderRadius: BorderRadius.all(Radius.circular(6)), boxShadow: AppShadows.raised),
                        child: CustomPaint(
                          key: const Key('ruled-paper'),
                          painter: const _RuledPaper(),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                            child: Column(spacing: 4, children: [
                              Text(d.message ?? '', textAlign: TextAlign.center, style: messageTextStyle.copyWith(fontStyle: FontStyle.italic, color: AppColors.heading)),
                              const AppIcon(AppIcons.heart, size: 18, color: AppArt.petalDeep, strokeWidth: 1.6),
                            ]),
                          ),
                        ),
                      ),
                      if (memories.isNotEmpty) ...[
                        const SizedBox(height: 26),
                        _Polaroids(memories),
                        const SizedBox(height: 18),
                      ],
                      if (d.photos.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: memories.isEmpty ? AppSpacing.xl : 0),
                          child: FilledButton(
                            style: AppButtonStyles.large,
                            onPressed: () => Scrollable.ensureVisible(_photos.currentContext!, duration: AppDurations.slow, curve: AppCurves.standard),
                            child: const Text('Explore your memories'),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          if (d.photos.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 22, AppSpacing.lg, AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: Row(key: _photos, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Semantics(header: true, child: Text('Photos', style: text.titleLarge!.copyWith(fontSize: 21, height: 24 / 21))),
                  Text(d.photos.length == 1 ? '1 photo' : '${d.photos.length} photos', style: helpTextStyle),
                ]),
              ),
            ),
            // Lazy: tiles (and their images) build only as they scroll into view. Three square columns, captions under them if any.
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverLayoutBuilder(
                builder: (context, c) => SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisExtent: (c.crossAxisExtent - 2 * AppSpacing.sm) / 3 + (captions ? 20 : 0),
                  ),
                  itemCount: d.photos.length,
                  itemBuilder: (_, i) => _PhotoTile(photo: d.photos[i], index: i, caption: captions),
                ),
              ),
            ),
          ],
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverToBoxAdapter(child: d.isOwner ? _DeleteAction(details: d) : const SizedBox(height: AppSpacing.lg)),
          ),
        ]),
      ),
    );
    if (!_showDawn) return page;
    return Stack(children: [
      page,
      Positioned.fill(
        key: const Key('dawn-transition'),
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _dawn,
            builder: (_, _) => Opacity(
              opacity: (1 - Curves.easeIn.transform(((_dawn.value - .6) / .4).clamp(0, 1))).toDouble(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [AppColors.midnight, AppArt.dawnMid, AppArt.dawnEnd],
                    stops: [0, .5 - _dawn.value * .4, 1 - _dawn.value * .6],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

String? _categoryLabel(CapsuleDetails d) => switch (d.category) {
      null || '' => null,
      'other' when d.customLabel?.isNotEmpty ?? false => d.customLabel,
      final c => '${c[0].toUpperCase()}${c.substring(1)}',
    };

/// Back to where the reader came from, else the Timeline.
class _Back extends StatelessWidget {
  const _Back({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Back',
        onPressed: () => context.canPop() ? context.pop() : context.go('/timeline'),
        icon: AppIcon(AppIcons.back, size: 22, color: color),
      );
}

/// The letter's faint rules, one per 30 px line of the message, edge to edge.
class _RuledPaper extends CustomPainter {
  const _RuledPaper();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppArt.paperRule
      ..strokeWidth = 1;
    // Under each 30 px line of text (top padding 26), clear of the descenders.
    for (var y = 26 + 30 + 1.5; y < size.height - 4; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_RuledPaper oldDelegate) => false;
}

/// Days : Hours : Mins with colons (C-15), the demo's Locked sizes.
class _Tiles extends StatelessWidget {
  const _Tiles(this.left);

  final Duration left;

  @override
  Widget build(BuildContext context) {
    String two(int n) => n.toString().padLeft(2, '0');
    const figures = TextStyle(fontFamily: AppFonts.sans, fontWeight: FontWeight.w500, fontFeatures: [FontFeature.tabularFigures()]);
    Widget tile(String value, String unit) => ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64),
          child: Column(children: [
            Text(value, style: figures.copyWith(fontSize: 38, height: 46 / 38, letterSpacing: -.5, color: AppColors.surface)),
            Text(unit, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: AppColors.starlight)),
          ]),
        );
    final colon = Text(':', style: figures.copyWith(fontSize: 30, height: 44 / 30, color: AppColors.rose300));
    return Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
      tile('${left.inDays}', 'Days'),
      colon,
      tile(two(left.inHours % 24), 'Hours'),
      colon,
      tile(two(left.inMinutes % 60), 'Mins'),
    ]);
  }
}

/// Up to three tilted polaroids, overlapping, the middle one lifted and on top (the demo's `.pols`).
class _Polaroids extends StatelessWidget {
  const _Polaroids(this.urls);

  final List<String> urls;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth * .34, n = urls.length;
          final tilt = n == 3 ? const [-8.0, 2.0, 9.0] : n == 2 ? const [-8.0, 9.0] : const [2.0];
          Widget figure(int i) => Transform.translate(
                offset: Offset((i - (n - 1) / 2) * c.maxWidth * .26, n != 2 && i == n ~/ 2 ? -10 : 0),
                child: Transform.rotate(
                  angle: tilt[i] * pi / 180,
                  child: Container(
                    width: w,
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 22),
                    decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(4)), boxShadow: AppShadows.raised),
                    child: AspectRatio(aspectRatio: 1, child: Image.network(urls[i], fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder())),
                  ),
                ),
              );
          return SizedBox(
            key: const Key('memories-row'),
            height: w + 16,
            child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              for (final i in n == 3 ? const [0, 2, 1] : [for (var i = 0; i < n; i++) i]) figure(i),
            ]),
          );
        }),
      );
}

/// Permanent delete with a second confirmation; a failure says so and offers a retry (BR-02, G-10).
class _DeleteAction extends ConsumerStatefulWidget {
  const _DeleteAction({required this.details});

  final CapsuleDetails details;

  @override
  ConsumerState<_DeleteAction> createState() => _DeleteActionState();
}

class _DeleteActionState extends ConsumerState<_DeleteAction> {
  Object? _error;
  var _busy = false;

  Future<void> _confirmAndDelete() async {
    final d = widget.details;
    final first = await showConfirmDialog(context,
        title: 'Delete this capsule permanently?', message: 'It is sealed, so this is the only way to remove it.', confirmLabel: 'Continue');
    if (!first || !mounted) return;
    final who = d.recipientName == null ? 'The recipient' : d.recipientName!;
    final second = await showConfirmDialog(context,
        title: 'Are you sure?',
        message: "This can't be undone. $who will lose access, and the message, photos and cover are deleted.",
        confirmLabel: 'Delete forever',
        destructive: true);
    if (second && mounted) await _delete();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(capsuleDetailsRepositoryProvider).deletePermanently(widget.details.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Capsule deleted.')));
      context.go('/timeline');
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            if (_error != null)
              Semantics(
                liveRegion: true,
                child: Text('The delete did not finish. ${messageFor(_error!)}', style: const TextStyle(color: AppColors.error)),
              ),
            Wrap(spacing: AppSpacing.sm, children: [
              if (_error != null) TextButton(onPressed: _busy ? null : _delete, child: const Text('Retry')),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: _busy ? null : _confirmAndDelete,
                child: const Text('Delete permanently'),
              ),
            ]),
          ],
        ),
      );
}

/// Read-only gallery tile; opens the Photo with its caption and description.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo, required this.index, required this.caption});

  final CapsulePhoto photo;
  final int index;

  /// Some Photo in the gallery has a caption, so every tile keeps a caption line.
  final bool caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = photo.caption?.isNotEmpty ?? false ? photo.caption! : 'Photo ${index + 1}';
    Widget image(BoxFit fit) => Image.network(photo.url, fit: fit, errorBuilder: (_, _, _) => const CoverPlaceholder());
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            insetPadding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(14)), child: AspectRatio(aspectRatio: 4 / 3, child: image(BoxFit.contain))),
                  if (photo.caption?.isNotEmpty ?? false) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(photo.caption!, textAlign: TextAlign.center, style: scriptTextStyle.copyWith(fontSize: 17, height: 24 / 17, color: AppColors.heading)),
                  ],
                  if (photo.description?.isNotEmpty ?? false) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(photo.description!, textAlign: TextAlign.center, style: text.bodyMedium),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Center(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))),
                ]),
              ),
            ),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(aspectRatio: 1, child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(12)), child: image(BoxFit.cover))),
          if (caption) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(photo.caption ?? '', style: text.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ]),
      ),
    );
  }
}
