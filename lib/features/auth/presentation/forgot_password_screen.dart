import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/widgets/app_icon.dart';
import '../providers.dart';
import 'auth_controllers.dart';
import 'auth_layout.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  var _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final ok = await ref.read(forgotControllerProvider.notifier).run((ref) => ref.read(authRepositoryProvider).forgotPassword(email));
    if (ok) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(forgotControllerProvider);
    return AuthLayout(
      title: 'Forgot password',
      art: AuthArt.lock,
      subtitle: _sent ? null : "Enter your email address and we'll send you a reset link.",
      alt: AuthAlt(link: 'Back to Log in', onPressed: () => context.go('/login')),
      children: [
        if (_sent)
          const AuthNote('If an account exists for that email, we sent a link to reset your password. It works for 1 hour.')
        else ...[
          TextField(
            controller: _email,
            decoration: authInput(context, 'Email address', AppIcons.mail),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
          ),
          if (state.error case final error?) ErrorText(messageFor(error)),
          AuthButton('Send reset link', onPressed: state.isLoading ? null : _submit),
        ],
      ],
    );
  }
}
