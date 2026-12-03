import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'status_badge.dart';

/// The demo's `.capsule` card; titles are always plain text.
/// [dense] is the phone grid (smaller type, no category); [horizontal] is the list row.
class CapsuleCard extends StatelessWidget {
  const CapsuleCard({
    super.key,
    required this.title,
    required this.status,
    required this.date,
    this.category,
    this.cover,
    this.countdown,
    this.onTap,
    this.sender,
    this.dense = false,
    this.horizontal = false,
    this.ready = false,
  });

  final String title;
  final BadgeStatus status;

  /// "Opens 7 Mar 2027", "Opened 11 Mar 2026" or "No date yet".
  final String date;
  final String? category;
  final Widget? cover;
  final Widget? countdown;
  final VoidCallback? onTap;

  /// Who sent a received Capsule ("From Rafi").
  final String? sender;
  final bool dense;
  final bool horizontal;

  /// Unlocked but not opened yet: "Ready to open" with a soft rose glow.
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final small = dense || horizontal;
    final meta = TextStyle(fontFamily: AppFonts.sans, fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
    Widget metaItem(AppIcons icon, String text) => Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: [
          AppIcon(icon, size: 14, color: AppColors.primary),
          Flexible(child: Text(text, style: meta, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]);

    final coverBox = ClipRRect(
      borderRadius: BorderRadius.all(Radius.circular(small ? 12 : 14)),
      child: AspectRatio(
        aspectRatio: horizontal ? 4 / 3 : 16 / 10,
        child: Stack(fit: StackFit.expand, children: [
          cover ?? const CoverPlaceholder(),
          Positioned(top: 10, left: 10, child: StatusBadge(
            status: status,
            dense: dense && !horizontal,
            onCover: true,
            label: ready ? 'Ready to open' : null,
            icon: ready ? AppIcons.sparkle : null,
          )),
        ]),
      ),
    );

    final body = Padding(
      padding: small ? const EdgeInsets.fromLTRB(12, 10, 12, 12) : const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: small ? 4 : 6,
        children: [
          Text(title,
              style: Theme.of(context).textTheme.titleMedium!.copyWith(fontSize: small ? 15 : 17, height: small ? 20 / 15 : 23 / 17),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          Wrap(spacing: 12, runSpacing: 4, children: [
            if (category != null && !(dense && !horizontal)) metaItem(AppIcons.tag, category!),
            metaItem(AppIcons.calendar, date),
          ]),
          ?countdown,
          if (sender case final sender?)
            Row(spacing: 6, children: [
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.accent, AppColors.rose300])),
                child: ExcludeSemantics(
                  child: Text(sender.characters.first.toUpperCase(),
                      style: const TextStyle(fontFamily: AppFonts.serif, fontSize: 10, height: 1, fontWeight: FontWeight.w500, color: AppColors.heading)),
                ),
              ),
              Flexible(child: Text('From $sender', style: meta.copyWith(fontWeight: FontWeight.w400), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
        boxShadow: ready ? const [...AppShadows.card, BoxShadow(color: AppUnlock.readyGlow, blurRadius: 18, spreadRadius: 1)] : AppShadows.card,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
          child: horizontal
              ? Row(children: [
                  Padding(padding: const EdgeInsets.all(6), child: SizedBox(width: 104, child: coverBox)),
                  Expanded(child: body),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(padding: EdgeInsets.fromLTRB(small ? 6 : 8, small ? 6 : 8, small ? 6 : 8, 0), child: coverBox),
                  body,
                ]),
        ),
      ),
    );
  }
}

/// The demo's `.ph`: blush gradient with a rose400 image icon.
class CoverPlaceholder extends StatelessWidget {
  const CoverPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(gradient: AppGradients.blush),
        child: Center(child: AppIcon(AppIcons.image, size: 26, color: AppArt.petalDeep)),
      );
}
