import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import 'auth_controllers.dart';
import 'auth_layout.dart';

class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(verifyControllerProvider.notifier).verify(widget.token));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(verifyControllerProvider);
    return AuthLayout(
      title: 'Verify your email',
      children: [
        switch (state) {
          AsyncLoading() => const Center(child: CircularProgressIndicator()),
          AsyncError(:final error) => ErrorText(
              error is LinkExpiredError ? 'This link has expired. Sign up again to get a new one.' : messageFor(error),
            ),
          _ => const Text('Your email is verified. You can log in now.'),
        },
        FilledButton(onPressed: () => context.go('/login'), child: const Text('Go to Log in')),
      ],
    );
  }
}
