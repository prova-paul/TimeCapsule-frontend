import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            spacing: AppSpacing.lg,
            children: [
              Semantics(header: true, child: Text('TimeCapsule', style: Theme.of(context).textTheme.displaySmall)),
              FilledButton(onPressed: () => context.go('/sign-up'), child: const Text('Sign up')),
              TextButton(onPressed: () => context.go('/login'), child: const Text('Log in')),
            ],
          ),
        ),
      ),
    );
  }
}
