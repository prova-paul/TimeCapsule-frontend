import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../domain/password_policy.dart';
import '../providers.dart';
import 'auth_controllers.dart';
import '../../../core/widgets/password_field.dart';
import 'auth_layout.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  var _done = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final password = _password.text;
    final ok = await ref.read(resetControllerProvider.notifier).run((ref) => ref.read(authRepositoryProvider).resetPassword(widget.token, password));
    if (ok) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(resetControllerProvider);
    final error = state.error;
    if (_done) {
      return AuthLayout(title: 'Reset password', icon: Icons.verified_user_rounded, children: [
        const Text('Your password is changed. Log in with your new password.'),
        FilledButton(onPressed: () => context.go('/login'), child: const Text('Go to Log in')),
      ]);
    }
    return AuthLayout(
      title: 'Reset password',
      icon: Icons.verified_user_rounded,
      subtitle: 'Create a new password for your account.',
      children: [
        Form(
          key: _form,
          child: PasswordField(
            controller: _password,
            label: 'New password',
            autofillHints: const [AutofillHints.newPassword],
            validator: (v) => isStrongPassword(v ?? '') ? null : messageFor(const ValidationError('WEAK_PASSWORD', ['password'])),
          ),
        ),
        if (error != null) ErrorText(messageFor(error)),
        if (error is LinkExpiredError) TextButton(onPressed: () => context.go('/forgot-password'), child: const Text('Forgot password')),
        FilledButton(onPressed: state.isLoading ? null : _submit, child: const Text('Set new password')),
      ],
    );
  }
}
