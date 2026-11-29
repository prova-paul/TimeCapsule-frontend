import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import 'auth_controllers.dart';
import 'auth_layout.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginControllerProvider);
    final error = state.error;
    return AuthLayout(
      title: 'Log in',
      children: [
        TextField(
          controller: _email,
          decoration: const InputDecoration(labelText: 'Email'),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
        ),
        TextField(
          controller: _password,
          decoration: const InputDecoration(labelText: 'Password'),
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _submit(),
        ),
        if (error != null) ErrorText(messageFor(error)),
        FilledButton(onPressed: state.isLoading ? null : _submit, child: const Text('Log in')),
        TextButton(onPressed: () => context.go('/forgot-password'), child: const Text('Forgot password?')),
        TextButton(onPressed: () => context.go('/sign-up'), child: const Text('Create an account')),
      ],
    );
  }

  void _submit() => ref.read(loginControllerProvider.notifier).submit(_email.text.trim(), _password.text);
}
