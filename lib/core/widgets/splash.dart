import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'decor.dart';

/// The demo's splash (C-06) while the app checks the session at start. It fades in only after
/// 400 ms, so a fast start never sees it and it never pads the load; phones have no HTML splash.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  var _shown = false;
  late final _timer = Timer(const Duration(milliseconds: 400), () => setState(() => _shown = true));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.midnight,
        body: Semantics(
          label: 'Loading TimeCapsule',
          liveRegion: true,
          child: AnimatedOpacity(
            key: const Key('splash'),
            opacity: _shown ? 1 : 0,
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 280),
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppGradients.night),
              child: Center(
                child: ExcludeSemantics(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('TimeCapsule',
                        style: TextStyle(fontFamily: AppFonts.serif, fontSize: 38, height: 46 / 38, fontWeight: FontWeight.w500, letterSpacing: -.5, color: AppColors.surface)),
                    const SizedBox(height: 6),
                    const Text('Capture today, cherish forever.',
                        style: TextStyle(fontFamily: AppFonts.serif, fontSize: 19, height: 26 / 19, fontStyle: FontStyle.italic, color: AppColors.petal)),
                    const SizedBox(height: 26),
                    const GlowingHourglass(size: 120),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
