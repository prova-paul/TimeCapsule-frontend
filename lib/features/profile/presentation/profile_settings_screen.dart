import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/session.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/files/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/phone_column.dart';
import '../../../core/widgets/character_counter.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/password_field.dart';
import '../../../core/widgets/user_avatar.dart';
import '../domain/profile_repository.dart';
import '../providers.dart';
import 'profile_controllers.dart';
import 'time_zone_picker.dart';

class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileControllerProvider);
    return Scaffold(
      body: Column(
        children: [
          const PageHeader(title: Text('Profile settings')),
          Expanded(
            child: SingleChildScrollView(
              // Room for the floating bottom nav.
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, bottomNavRoom(context)),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      switch (profile) {
                        AsyncData(value: final p) => _ProfileForm(key: ValueKey(p), profile: p),
                        AsyncError(:final error) => Text(messageFor(error)),
                        _ => const Center(child: CircularProgressIndicator()),
                      },
                      TextButton.icon(
                        onPressed: () async {
                          final ok = await showConfirmDialog(context,
                              title: 'Log out?', message: 'Are you sure you want to log out?', confirmLabel: 'Log out', icon: AppIcons.logout);
                          if (ok) await ref.read(sessionProvider.notifier).logout();
                        },
                        icon: const AppIcon(AppIcons.logout, size: 18, color: AppColors.primaryStrong),
                        label: const Text('Log out'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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
  var _statusOk = false;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _say(String status, {bool ok = false}) => setState(() {
    _status = status;
    _statusOk = ok;
  });

  Future<void> _pickAvatar() async {
    final image = await ref.read(imagePickerProvider)();
    if (image == null || !mounted) return;
    if (imageRejection(image) case final rejected?) return _say(messageFor(rejected));
    final error = await ref.read(profileControllerProvider.notifier).uploadAvatar(image);
    if (error != null && mounted) _say(messageFor(error));
  }

  Future<void> _pickZone() async {
    final zones = await ref.read(profileRepositoryProvider).timeZones();
    if (!mounted) return;
    final zone = await pickTimeZone(context, zones, selected: _zone);
    if (zone != null) setState(() => _zone = zone);
  }

  /// "Change password" opens a dialog (C-18); the result shows on the page.
  Future<void> _changePassword() async {
    final changed = await showDialog<bool>(context: context, builder: (_) => const _PasswordDialog());
    if (changed == true && mounted) _say('Password changed.', ok: true);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return _say('Enter your name.');
    setState(() => _saving = true);
    final error = await ref.read(profileControllerProvider.notifier).save(fullName: name, remindersEnabled: _reminders, homeTimeZone: _zone);
    if (!mounted) return;
    _saving = false;
    error == null ? _say('Saved.', ok: true) : _say(messageFor(error));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The demo's `.who`: 96 px avatar with a camera button, name, email.
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 20),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  UserAvatar(key: const Key('profile-avatar'), name: widget.profile.fullName, url: widget.profile.avatarUrl, radius: 48),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: IconButton(
                      tooltip: 'Change photo',
                      onPressed: _pickAvatar,
                      padding: EdgeInsets.zero,
                      icon: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppGradients.rose,
                          border: Border.all(color: AppColors.background, width: 3),
                        ),
                        child: const Center(child: AppIcon(AppIcons.camera, size: 16, color: AppColors.surface)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(widget.profile.fullName, style: text.titleLarge!.copyWith(height: 24 / 22), textAlign: TextAlign.center),
              Text(
                widget.profile.email,
                style: text.bodyMedium!.copyWith(height: 24 / 14, color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              LabeledField(
                label: 'Full name',
                child: ValueListenableBuilder(
                  valueListenable: _name,
                  builder: (context, value, _) => Semantics(
                    label: 'Full name',
                    child: TextField(
                      controller: _name,
                      maxLength: 80,
                      decoration: InputDecoration(counter: CharacterCounter(length: value.text.length, max: 80, reserveLine: true)),
                    ),
                  ),
                ),
              ),
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Text('Email', style: fieldLabelStyle),
                    Text(widget.profile.email, style: text.bodyMedium!.copyWith(fontSize: 15, height: 18 / 15)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          key: const Key('settings-card'),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SettingRow(
                icon: AppIcons.bell,
                title: 'Reminders',
                subtitle: 'In-app reminders 7 days and 1 day before a capsule opens',
                onTap: () => setState(() => _reminders = !_reminders),
                trailing: Switch(value: _reminders, onChanged: (v) => setState(() => _reminders = v)),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.divider),
              _SettingRow(icon: AppIcons.globe, title: 'Home time zone', subtitle: _zone, onTap: _pickZone, button: true),
              const Divider(height: 1, thickness: 1, color: AppColors.divider),
              _SettingRow(icon: AppIcons.lock, title: 'Change password', subtitle: 'You stay signed in on this device', onTap: _changePassword, button: true),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(style: AppButtonStyles.large, onPressed: _saving ? null : _save, child: const Text('Save changes')),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 20),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _status ?? '',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w500, color: _statusOk ? AppColors.success : AppColors.error),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The demo's `.srow`: rose icon, title and subtitle, then a switch or a chevron.
class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.icon, required this.title, required this.subtitle, required this.onTap, this.trailing, this.button = false});

  final AppIcons icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool button;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: button,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                AppIcon(icon, size: 20, color: AppColors.primary),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600, color: AppColors.heading),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(fontSize: 12, height: 24 / 12, color: AppColors.textSecondary), // inline in the demo: 24 px lines
                      ),
                    ],
                  ),
                ),
                trailing ?? const AppIcon(AppIcons.chevronRight, size: 18, color: AppColors.plum400),
              ],
            ),
          ),
        ),
      ),
    ),
  );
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
      // The demo's `.dialog` with its `.icon-circle`.
      contentPadding: const EdgeInsets.fromLTRB(28, 12, 28, 0),
      actionsPadding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
      icon: Container(
        width: 60,
        height: 60,
        decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
        child: const Center(child: AppIcon(AppIcons.lock, size: 26, color: AppColors.primary)),
      ),
      title: const Text('Change password', textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            LabeledField(
              label: 'Current password',
              child: PasswordField(
                controller: _current,
                label: 'Current password',
                lockIcon: false,
                labelAbove: true,
                autofillHints: const [AutofillHints.password],
              ),
            ),
            LabeledField(
              label: 'New password',
              child: PasswordField(
                controller: _next,
                label: 'New password',
                lockIcon: false,
                labelAbove: true,
                autofillHints: const [AutofillHints.newPassword],
              ),
            ),
            if (message != null)
              Semantics(
                liveRegion: true,
                child: Text(message, style: const TextStyle(color: AppColors.error)),
              ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: state is AsyncLoading ? null : _submit, child: const Text('Change password')),
      ],
    );
  }
}
