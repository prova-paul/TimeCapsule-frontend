import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'auth_layout.dart';

class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthLayout(
        title: 'Check your email',
        children: [
          const Text('We sent you a link to verify your email. It works for 24 hours. Open it, then log in.'),
          TextButton(onPressed: () => context.go('/login'), child: const Text('Go to Log in')),
        ],
      );
}
