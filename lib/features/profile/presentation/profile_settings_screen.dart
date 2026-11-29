import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/session.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/files/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/character_counter.dart';
import '../domain/profile_repository.dart';
import '../providers.dart';
import 'profile_controllers.dart';
import 'time_zone_picker.dart';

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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xl,
                children: [
                  Semantics(header: true, child: Text('Profile settings', style: text.headlineMedium)),
                  // shortcut: the Timeline (#14) becomes the home with its own "New capsule" action.
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(onPressed: () => context.go('/capsules/new'), child: const Text('New capsule')),
                  ),
                  switch (profile) {
                    AsyncData(value: final p) => _ProfileForm(key: ValueKey(p), profile: p),
                    AsyncError(:final error) => Text(messageFor(error)),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                  const _PasswordForm(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(onPressed: () => ref.read(sessionProvider.notifier).logout(), child: const Text('Log out')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({super.key, required this.profile});

  final Profile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final _name = TextEditingController(text: widget.profile.fullName);
  late var _reminders = widget.profile.remindersEnabled;
  late var _zone = widget.profile.homeTimeZone;
  String? _status;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final image = await ref.read(imagePickerProvider)();
    if (image == null || !mounted) return;
    if (imageRejection(image) case final rejected?) return setState(() => _status = messageFor(rejected));
    final error = await ref.read(profileControllerProvider.notifier).uploadAvatar(image);
    if (error != null && mounted) setState(() => _status = messageFor(error));
  }

  Future<void> _pickZone() async {
    final zones = await ref.read(profileRepositoryProvider).timeZones();
    if (!mounted) return;
    final zone = await pickTimeZone(context, zones);
    if (zone != null) setState(() => _zone = zone);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _status = 'Enter your name.');
    setState(() => _saving = true);
    final error = await ref.read(profileControllerProvider.notifier).save(fullName: name, remindersEnabled: _reminders, homeTimeZone: _zone);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _status = error == null ? 'Saved.' : messageFor(error);
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Row(
          spacing: AppSpacing.md,
          children: [
            CircleAvatar(
              radius: AppSpacing.xxl,
              backgroundColor: AppColors.secondary,
              foregroundImage: widget.profile.avatarUrl == null ? null : NetworkImage(widget.profile.avatarUrl!),
              // Expired or blocked URL: fall back to the initial.
              onForegroundImageError: widget.profile.avatarUrl == null ? null : (_, _) {},
              child: ExcludeSemantics(child: Text(widget.profile.fullName.characters.firstOrNull?.toUpperCase() ?? '')),
            ),
            TextButton(onPressed: _pickAvatar, child: const Text('Change photo')),
          ],
        ),
        Text('Email', style: text.labelMedium),
        Text(widget.profile.email, style: text.bodyLarge),
        ValueListenableBuilder(
          valueListenable: _name,
          builder: (context, value, _) => TextField(
            controller: _name,
            maxLength: 80,
            decoration: InputDecoration(labelText: 'Full name', counter: CharacterCounter(length: value.text.length, max: 80)),
          ),
        ),
        SwitchListTile(
          title: const Text('Reminders'),
          subtitle: const Text('In-app reminders 7 days and 1 day before a capsule opens'),
          value: _reminders,
          onChanged: (v) => setState(() => _reminders = v),
        ),
        ListTile(
          title: const Text('Home time zone'),
          subtitle: Text(_zone),
          trailing: const Icon(Icons.search_rounded),
          onTap: _pickZone,
        ),
        if (_status case final status?) Semantics(liveRegion: true, child: Text(status)),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(onPressed: _saving ? null : _save, child: const Text('Save changes')),
        ),
      ],
    );
  }
}

class _PasswordForm extends ConsumerStatefulWidget {
  const _PasswordForm();

  @override
  ConsumerState<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends ConsumerState<_PasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  bool _strong(String p) => p.length >= 8 && RegExp(r'\p{L}', unicode: true).hasMatch(p) && RegExp(r'\d').hasMatch(p);

  void _submit() {
    if (!_strong(_next.text)) return setState(() => _localError = messageFor(const ValidationError('WEAK_PASSWORD', ['password'])));
    setState(() => _localError = null);
    ref.read(changePasswordControllerProvider.notifier).submit(_current.text, _next.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(changePasswordControllerProvider);
    final message = _localError ??
        switch (state) {
          AsyncError(:final error) => messageFor(error),
          AsyncData() => 'Password changed.',
          _ => null,
        };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Text('Change password', style: Theme.of(context).textTheme.titleMedium),
        TextField(controller: _current, obscureText: true, decoration: const InputDecoration(labelText: 'Current password')),
        TextField(controller: _next, obscureText: true, decoration: const InputDecoration(labelText: 'New password')),
        if (message != null) Semantics(liveRegion: true, child: Text(message)),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            style: AppButtonStyles.secondary,
            onPressed: state is AsyncLoading ? null : _submit,
            child: const Text('Change password'),
          ),
        ),
      ],
    );
  }
}
