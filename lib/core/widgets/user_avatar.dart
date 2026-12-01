import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The user's photo, or their initial in white on the rose gradient (white stays ≥ 4.5 : 1 on it).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url, this.radius = 18});

  final String name;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.rose,
          border: Border.all(color: AppColors.surface, width: radius > 30 ? 4 : 2),
          boxShadow: AppShadows.raised,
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
              style: TextStyle(fontFamily: AppFonts.serif, fontSize: radius * .9, color: AppColors.surface),
            ),
          ),
        ),
      );
}
