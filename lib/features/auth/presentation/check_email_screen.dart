import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'auth_layout.dart';

class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthLayout(
        title: 'Check your email',
        art: AuthArt.email,
        subtitle: 'We sent you a link to verify your email. It works for 24 hours. Open it, then log in.',
        // C-09: no resend endpoint; signing up again resends the link.
        alt: AuthAlt(lead: "Didn't get it?", link: 'Sign up again', onPressed: () => context.go('/sign-up')),
        children: [AuthButton('Go to Log in', onPressed: () => context.go('/login'))],
      );
}
