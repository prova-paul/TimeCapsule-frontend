import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/widgets/app_icon.dart';
import 'auth_controllers.dart';
import '../../../core/widgets/password_field.dart';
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
      title: 'Welcome back',
      subtitle: 'Log in to continue your journey',
      alt: AuthAlt(lead: "Don't have an account?", link: 'Create an account', onPressed: () => context.go('/sign-up')),
      children: [
        TextField(
          controller: _email,
          decoration: authInput(context, 'Email address', AppIcons.mail),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
        ),
        PasswordField(controller: _password, label: 'Password', autofillHints: const [AutofillHints.password], onSubmitted: (_) => _submit()),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
            onPressed: () => context.go('/forgot-password'),
            child: const Text('Forgot password?'),
          ),
        ),
        if (error != null) ErrorText(messageFor(error)),
        AuthButton('Log in', onPressed: state.isLoading ? null : _submit),
      ],
    );
  }

  void _submit() => ref.read(loginControllerProvider.notifier).submit(_email.text.trim(), _password.text);
}
