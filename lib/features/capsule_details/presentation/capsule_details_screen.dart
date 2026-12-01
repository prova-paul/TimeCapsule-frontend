import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/clock.dart';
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
  const CapsuleDetailsScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: switch (ref.watch(capsuleDetailsProvider(id))) {
        AsyncData(:final value) when !value.sealed => _ToEditor(id: id),
        AsyncData(:final value) when value.unlocked => _Unlocked(details: value),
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
    final upcoming = left != null && left <= const Duration(days: 30);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            // Midnight hero (C-03): glowing hourglass, title, local date, Days : Hours : Mins (C-15).
            Container(
              key: const Key('locked-hero'),
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: const BoxDecoration(gradient: AppGradients.night, borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog)), boxShadow: AppShadows.raised),
              child: Column(spacing: AppSpacing.md, children: [
                Row(children: [
                  _Back(color: AppColors.surface),
                  const Spacer(),
                  StatusBadge(status: upcoming ? BadgeStatus.upcoming : BadgeStatus.sealed),
                ]),
                const GlowingHourglass(size: 140),
                Semantics(
                  header: true,
                  child: Text((d.title?.isNotEmpty ?? false) ? d.title! : 'Untitled capsule', textAlign: TextAlign.center, style: text.headlineMedium!.copyWith(color: AppColors.surface)),
                ),
                if (local != null)
                  Text(
                    'Opens on ${dates.formatFullDate(local)} at ${dates.formatTimeOfDay(TimeOfDay.fromDateTime(local))} (${local.timeZoneName})',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium!.copyWith(color: AppColors.starlight),
                  ),
                if (left != null) ...[
                  Text('Your capsule will open in', style: text.bodyLarge!.copyWith(color: AppColors.surface)),
                  Semantics(
                    container: true,
                    label: 'Opens in ${countdownText(left.isNegative ? Duration.zero : left)}',
                    excludeSemantics: true,
                    child: _Tiles(left.isNegative ? Duration.zero : left),
                  ),
                ],
                Text('Until then, keep dreaming…', style: scriptTextStyle.copyWith(color: AppColors.petal)),
              ]),
            ),
            const SizedBox(height: AppSpacing.xl),
            DecoratedBox(
              key: const Key('locked-info'),
              decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.raised),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.sm, children: [
                  if (recipient != null) _Fact('For', recipient),
                  if (local != null) _Fact('Opens', dates.formatFullDate(local)),
                  if (_categoryLabel(d) case final category?) _Fact('Category', category),
                  Text('The message and photos stay hidden until the day. Not even you can open it early.', style: text.bodyMedium),
                ]),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
              child: AspectRatio(
                aspectRatio: AppSizes.coverAspect,
                child: d.coverUrl == null
                    ? const CoverPlaceholder()
                    : Image.network(d.coverUrl!, fit: BoxFit.cover, semanticLabel: 'Cover image', errorBuilder: (_, _, _) => const CoverPlaceholder()),
              ),
            ),
            // Reopen later (spec: Invite Message after sealing); never for a Self-addressed Capsule.
            if (d.isOwner && !d.recipientIsSelf && d.recipientName != null && d.recipientEmail != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => showInviteDialog(context, ref, recipientName: d.recipientName!, recipientEmail: d.recipientEmail!, ownerName: d.ownerName ?? ''),
                  child: Text('Let ${d.recipientName} know'),
                ),
              ),
            if (d.isOwner) _DeleteAction(details: d),
          ],
        ),
      ),
    );
  }
}

/// Capsule Details – Unlocked: the Message in the reading style, read-only.
class _Unlocked extends ConsumerStatefulWidget {
  const _Unlocked({required this.details});

  final CapsuleDetails details;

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
    if (!_dawn.isAnimating && !_dawn.isCompleted && !MediaQuery.disableAnimationsOf(context)) {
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
    final who = !d.isOwner ? null : d.recipientIsSelf ? 'For you' : d.recipientName == null ? null : 'For ${d.recipientName}';
    final title = (d.title?.isNotEmpty ?? false) ? d.title! : 'Untitled capsule';
    final memories = [?d.coverUrl, for (final p in d.photos) p.url].take(3).toList();
    final page = Center(
      child: ConstrainedBox(
        key: const Key('reading-column'),
        constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, 0),
            sliver: SliverList.list(children: [
            Row(children: [const _Back(color: AppColors.heading), const Spacer(), const StatusBadge(status: BadgeStatus.unlocked)]),
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              header: true,
              child: Text(
                [title, if (d.openingDate != null) 'opened ${MaterialLocalizations.of(context).formatMediumDate(d.openingDate!)}'].join(' · '),
                textAlign: TextAlign.center,
                style: text.titleSmall!.copyWith(color: AppColors.primaryStrong),
              ),
            ),
            if (who != null) Text(who, textAlign: TextAlign.center, style: text.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
            DecoratedBox(
              key: const Key('letter-card'),
              decoration: const BoxDecoration(color: AppArt.paper, borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)), boxShadow: AppShadows.raised),
              child: CustomPaint(
                key: const Key('ruled-paper'),
                painter: const _RuledPaper(),
                child: Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xxl, AppSpacing.xl, AppSpacing.xxl), child: Text(d.message ?? '', style: messageTextStyle)),
              ),
            ),
            if (memories.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxl),
              SizedBox(
                key: const Key('memories-row'),
                height: 170,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (final (i, url) in memories.indexed)
                    Transform.translate(
                      offset: Offset(memories.length == 1 ? 0 : (1 - i) * 14.0, i == 1 ? -10 : 0),
                      child: SizedBox(
                        width: 120,
                        child: Polaroid(
                          angle: memories.length == 1 ? 0 : (i - 1) * .1,
                          child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder()),
                        ),
                      ),
                    ),
                ]),
              ),
            ],
            if (d.photos.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: () => Scrollable.ensureVisible(_photos.currentContext!, duration: AppDurations.slow, curve: AppCurves.standard),
                child: const Text('Explore your memories'),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Row(key: _photos, children: [
                Semantics(header: true, child: Text('Photos', style: text.titleLarge)),
                const Spacer(),
                Text(d.photos.length == 1 ? '1 photo' : '${d.photos.length} photos', style: text.bodyMedium),
              ]),
              const SizedBox(height: AppSpacing.md),
            ],
          ]),
          ),
          // Lazy: tiles (and their images) build only as they scroll into view.
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                mainAxisExtent: 220,
              ),
              itemCount: d.photos.length,
              itemBuilder: (_, i) => _PhotoTile(photo: d.photos[i], index: i),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            sliver: SliverToBoxAdapter(child: d.isOwner ? _DeleteAction(details: d) : const SizedBox.shrink()),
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
        icon: Icon(Icons.arrow_back_rounded, color: color),
      );
}

/// One "label  value" line of the Locked facts card.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 96, child: Text(label, style: text.bodyMedium)),
      Expanded(child: Text(value, style: text.titleSmall!.copyWith(color: AppColors.heading))),
    ]);
  }
}

/// Faint ruled lines under the letter, one per 30 px line of the message style.
class _RuledPaper extends CustomPainter {
  const _RuledPaper();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.secondary
      ..strokeWidth = 1;
    for (var y = AppSpacing.xxl + 30.0; y < size.height - AppSpacing.lg; y += 30) {
      canvas.drawLine(Offset(AppSpacing.lg, y), Offset(size.width - AppSpacing.lg, y), line);
    }
  }

  @override
  bool shouldRepaint(_RuledPaper oldDelegate) => false;
}

/// Days : Hours : Mins with colons (C-15).
class _Tiles extends StatelessWidget {
  const _Tiles(this.left);

  final Duration left;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    String two(int n) => n.toString().padLeft(2, '0');
    Widget tile(String value, String unit) => SizedBox(
          width: 76,
          child: Column(children: [
            Text(value, style: text.displaySmall!.copyWith(color: AppColors.surface, fontFamily: AppFonts.sans, fontFeatures: const [FontFeature.tabularFigures()])),
            Text(unit, style: text.labelMedium!.copyWith(color: AppColors.starlight)),
          ]),
        );
    final colon = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Text(':', style: text.headlineMedium!.copyWith(color: AppColors.petal)),
    );
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      tile('${left.inDays}', 'Days'),
      colon,
      tile(two(left.inHours % 24), 'Hours'),
      colon,
      tile(two(left.inMinutes % 60), 'Mins'),
    ]);
  }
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
  const _PhotoTile({required this.photo, required this.index});

  final CapsulePhoto photo;
  final int index;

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
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
        onTap: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.md, children: [
                ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)), child: image(BoxFit.contain)),
                if (photo.caption?.isNotEmpty ?? false) Text(photo.caption!, style: text.titleMedium),
                if (photo.description?.isNotEmpty ?? false) Text(photo.description!, style: text.bodyMedium),
              ]),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.xs, children: [
          Expanded(child: ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)), child: image(BoxFit.cover))),
          Text(photo.caption ?? '', style: text.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}
