import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/capsule_card.dart';
import '../../../core/widgets/countdown.dart';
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
    final recipient = d.recipientName == null ? null : 'For ${d.recipientName}${d.recipientEmail == null ? '' : ' (${d.recipientEmail})'}';
    final upcoming = left != null && left <= const Duration(days: 30);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
              child: AspectRatio(
                aspectRatio: AppSizes.coverAspect,
                child: d.coverUrl == null
                    ? const CoverPlaceholder()
                    : Image.network(d.coverUrl!, fit: BoxFit.cover, semanticLabel: 'Cover image', errorBuilder: (_, _, _) => const CoverPlaceholder()),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Align(alignment: Alignment.centerLeft, child: StatusBadge(status: upcoming ? BadgeStatus.upcoming : BadgeStatus.sealed)),
            const SizedBox(height: AppSpacing.md),
            Semantics(header: true, child: Text((d.title?.isNotEmpty ?? false) ? d.title! : 'Untitled capsule', style: text.headlineMedium)),
            const SizedBox(height: AppSpacing.sm),
            if (recipient != null) Text(recipient, style: text.bodyLarge),
            if (local != null)
              Text(
                'Opens on ${dates.formatFullDate(local)} at ${dates.formatTimeOfDay(TimeOfDay.fromDateTime(local))} (${local.timeZoneName})',
                style: text.bodyMedium,
              ),
            const SizedBox(height: AppSpacing.xl),
            if (left != null) Countdown(remaining: left.isNegative ? Duration.zero : left),
            const SizedBox(height: AppSpacing.lg),
            Text('The message and photos stay hidden until then.', style: text.bodyMedium),
          ],
        ),
      ),
    );
  }
}
