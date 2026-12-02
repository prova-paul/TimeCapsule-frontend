import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The user's photo, or their initial in white on the demo's light rose gradient.
/// Ringed like the demo's `.avatar`: 2 px white then 1 px rose200; the large Profile one gets a 4 px ring and soft shadow.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url, this.radius = 19});

  final String name;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final large = radius > 30;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.avatar, // the initial is decorative; the name is shown or read out beside it
        border: Border.all(color: AppColors.surface, width: large ? 4 : 2),
        boxShadow: large
            ? AppShadows.avatar
            : const [BoxShadow(color: AppColors.rose200, spreadRadius: 1)],
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: Colors.transparent,
        foregroundImage: url == null ? null : NetworkImage(url!),
        // Expired or blocked URL: fall back to the initial.
        onForegroundImageError: url == null ? null : (_, _) {},
        child: ExcludeSemantics(
          child: Text(
            name.characters.firstOrNull?.toUpperCase() ?? '',
            style: TextStyle(fontFamily: AppFonts.serif, fontWeight: FontWeight.w500, fontSize: radius * .8, color: AppColors.surface),
          ),
        ),
      ),
    );
  }
}
