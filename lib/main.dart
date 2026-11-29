import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'features/auth/presentation/landing_screen.dart';

void main() {
  runApp(const TimeCapsuleApp());
  // Web builds hide the semantics tree by default; Playwright and screen readers need it.
  SemanticsBinding.instance.ensureSemantics();
}

class TimeCapsuleApp extends StatelessWidget {
  const TimeCapsuleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'TimeCapsule', home: LandingScreen());
  }
}
