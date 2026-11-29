import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/session.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/profile_repository.dart';
import '../providers.dart';

class ProfileController extends AsyncNotifier<Profile> {
  @override
  Future<Profile> build() => ref.read(profileRepositoryProvider).fetch();
}

final profileControllerProvider = AsyncNotifierProvider.autoDispose<ProfileController, Profile>(ProfileController.new);

class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final profile = ref.watch(profileControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.lg,
            children: [
              Semantics(header: true, child: Text('Profile settings', style: text.headlineMedium)),
              switch (profile) {
                AsyncData(value: final p) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(p.fullName, style: text.titleMedium),
                      Text(p.email, style: text.labelMedium),
                    ],
                  ),
                AsyncError(:final error) => Text(messageFor(error)),
                _ => const CircularProgressIndicator(),
              },
              TextButton(onPressed: () => ref.read(sessionProvider.notifier).logout(), child: const Text('Log out')),
            ],
          ),
        ),
      ),
    );
  }
}
