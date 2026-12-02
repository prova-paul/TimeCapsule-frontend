import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/widgets/app_icon.dart';
import '../domain/password_policy.dart';
import 'auth_controllers.dart';
import '../../../core/widgets/password_field.dart';
import 'auth_layout.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final ok = await ref.read(signUpControllerProvider.notifier).submit(fullName: _name.text.trim(), email: _email.text.trim(), password: _password.text);
    if (ok && mounted) context.go('/check-email');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signUpControllerProvider);
    final error = state.error;
    return AuthLayout(
      title: 'Create your account',
      subtitle: 'Start your journey of memories',
      alt: AuthAlt(lead: 'Already have an account?', link: 'Log in', onPressed: () => context.go('/login')),
      children: [
        Form(
          key: _form,
          child: Column(
            spacing: 14,
            children: [
              TextFormField(
                controller: _name,
                decoration: authInput(context, 'Full name', AppIcons.user),
                maxLength: 80,
                autofillHints: const [AutofillHints.name],
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name.' : null,
              ),
              TextFormField(
                controller: _email,
                decoration: authInput(context, 'Email address', AppIcons.mail),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email.',
              ),
              PasswordField(
                controller: _password,
                label: 'Password',
                autofillHints: const [AutofillHints.newPassword],
                validator: (v) => isStrongPassword(v ?? '') ? null : messageFor(const ValidationError('WEAK_PASSWORD', ['password'])),
              ),
            ],
          ),
        ),
        if (error != null) ErrorText(messageFor(error)),
        AuthButton('Sign up', onPressed: state.isLoading ? null : _submit),
      ],
    );
  }
}
