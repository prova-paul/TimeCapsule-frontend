import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/session.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/files/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/password_field.dart';
import '../../../core/widgets/character_counter.dart';
import '../../../core/widgets/user_avatar.dart';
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
                  switch (profile) {
                    AsyncData(value: final p) => _ProfileForm(key: ValueKey(p), profile: p),
                    AsyncError(:final error) => Text(messageFor(error)),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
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
      spacing: AppSpacing.lg,
      children: [
        Column(
          spacing: AppSpacing.sm,
          children: [
            Stack(clipBehavior: Clip.none, children: [
              UserAvatar(key: const Key('profile-avatar'), name: widget.profile.fullName, url: widget.profile.avatarUrl, radius: 52),
              Positioned(
                right: -6,
                bottom: -6,
                child: Material(
                  color: AppColors.surface,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: IconButton(
                    tooltip: 'Change photo',
                    onPressed: _pickAvatar,
                    icon: const Icon(Icons.photo_camera_outlined, color: AppColors.primaryStrong, size: AppSizes.iconDense),
                  ),
                ),
              ),
            ]),
            Text(widget.profile.fullName, style: text.headlineSmall),
          ],
        ),
        _Section(children: [
          ValueListenableBuilder(
            valueListenable: _name,
            builder: (context, value, _) => TextField(
              controller: _name,
              maxLength: 80,
              decoration: InputDecoration(labelText: 'Full name', counter: CharacterCounter(length: value.text.length, max: 80)),
            ),
          ),
          Text('Email', style: text.labelLarge),
          Text(widget.profile.email, style: text.bodyLarge),
        ]),
        _Section(key: const Key('settings-card'), padding: EdgeInsets.zero, children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications_none_rounded, color: AppColors.primaryStrong),
            title: const Text('Reminders'),
            subtitle: const Text('In-app reminders 7 days and 1 day before a capsule opens'),
            value: _reminders,
            onChanged: (v) => setState(() => _reminders = v),
          ),
          ListTile(
            leading: const Icon(Icons.public_rounded, color: AppColors.primaryStrong),
            title: const Text('Home time zone'),
            subtitle: Text(_zone),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _pickZone,
          ),
          const _PasswordRow(),
        ]),
        if (_status case final status?) Semantics(liveRegion: true, child: Text(status)),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Save changes')),
      ],
    );
  }
}

/// A white rounded card on Material, so list-tile ink shows.
class _Section extends StatelessWidget {
  const _Section({super.key, required this.children, this.padding = const EdgeInsets.all(AppSpacing.lg)});

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
        child: Padding(
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: padding == EdgeInsets.zero ? 0 : AppSpacing.sm, children: children),
        ),
      );
}

/// "Change password" opens a dialog (C-18); the result shows on the page.
class _PasswordRow extends StatefulWidget {
  const _PasswordRow();

  @override
  State<_PasswordRow> createState() => _PasswordRowState();
}

class _PasswordRowState extends State<_PasswordRow> {
  var _changed = false;

  Future<void> _open() async {
    final changed = await showDialog<bool>(context: context, builder: (_) => const _PasswordDialog());
    if (mounted) setState(() => _changed = changed ?? false);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          leading: const Icon(Icons.lock_outline_rounded, color: AppColors.primaryStrong),
          title: const Text('Change password'),
          subtitle: const Text('You stay signed in on this device'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: _open,
        ),
        if (_changed) Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md), child: Semantics(liveRegion: true, child: const Text('Password changed.'))),
      ]);
}

class _PasswordDialog extends ConsumerStatefulWidget {
  const _PasswordDialog();

  @override
  ConsumerState<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends ConsumerState<_PasswordDialog> {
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

  Future<void> _submit() async {
    if (!_strong(_next.text)) return setState(() => _localError = messageFor(const ValidationError('WEAK_PASSWORD', ['password'])));
    setState(() => _localError = null);
    await ref.read(changePasswordControllerProvider.notifier).submit(_current.text, _next.text);
    if (mounted && ref.read(changePasswordControllerProvider) is AsyncData) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(changePasswordControllerProvider);
    final message = _localError ?? (state is AsyncError ? messageFor(state.error) : null);
    return AlertDialog(
      title: const Text('Change password'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.md, children: [
          PasswordField(controller: _current, label: 'Current password', autofillHints: const [AutofillHints.password]),
          PasswordField(controller: _next, label: 'New password', autofillHints: const [AutofillHints.newPassword]),
          if (message != null) Semantics(liveRegion: true, child: Text(message, style: const TextStyle(color: AppColors.error))),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: state is AsyncLoading ? null : _submit, child: const Text('Change password')),
      ],
    );
  }
}
