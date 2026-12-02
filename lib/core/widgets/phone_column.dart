import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The app is the mobile design at every width (04-mobile-app.html): on a wide window it sits in a
/// centred phone-width column on the blush page, and every screen sees that width, so it lays out as on a phone.
const phoneMaxWidth = 440.0;

/// Room at the end of a tab page so its last item clears the floating bottom nav: the design's 120 px,
/// or more on a phone whose system bar makes the nav taller (the shell's `extendBody` reports its height).
double bottomNavRoom(BuildContext context) => max(120, MediaQuery.paddingOf(context).bottom + AppSpacing.lg);

class PhoneColumn extends StatelessWidget {
  const PhoneColumn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final width = min(mq.size.width, phoneMaxWidth);
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: SizedBox(
          key: const Key('phone-column'),
          width: width,
          height: mq.size.height,
          child: MediaQuery(data: mq.copyWith(size: Size(width, mq.size.height)), child: ClipRect(child: child)),
        ),
      ),
    );
  }
}
