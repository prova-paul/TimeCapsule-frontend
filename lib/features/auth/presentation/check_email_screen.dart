import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'auth_layout.dart';

class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthLayout(
        title: 'Check your email',
        icon: Icons.mark_email_read_rounded,
        children: [
          const Text('We sent you a link to verify your email. It works for 24 hours. Open it, then log in.', textAlign: TextAlign.center),
          FilledButton(onPressed: () => context.go('/login'), child: const Text('Go to Log in')),
          // C-09: no resend endpoint; signing up again resends the link.
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text("Didn't get it?"),
            TextButton(onPressed: () => context.go('/sign-up'), child: const Text('Sign up again')),
          ]),
        ],
      );
}
