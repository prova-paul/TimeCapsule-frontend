import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/files/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/widgets/capsule_card.dart';
import '../../../core/widgets/character_counter.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/invite_message.dart';
import '../domain/capsule_draft.dart';
import 'draft_controller.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key, this.id});

  /// Null for a new Draft.
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(draftControllerProvider(id));
    return Scaffold(
      body: SafeArea(
        child: switch (draft) {
          AsyncData(:final value) => _EditorForm(id: id, initial: value),
          AsyncError(:final error) => Center(child: Text(messageFor(error))),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

enum _RecipientChoice { none, self, someoneElse }

/// One picked file in the upload list.
class _Upload {
  _Upload(this.image, this.reason);

  final PickedImage image;
  String? reason;
  double progress = 0;
  bool done = false;
}

const _maxPhotos = 30;
const _parallelUploads = 3;

final _email = RegExp(r'^\S+@\S+\.\S+$');

class _EditorForm extends ConsumerStatefulWidget {
  const _EditorForm({required this.id, required this.initial});

  final String? id;
  final CapsuleDraft? initial;

  @override
  ConsumerState<_EditorForm> createState() => _EditorFormState();
}

class _EditorFormState extends ConsumerState<_EditorForm> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _label = TextEditingController(text: widget.initial?.customLabel);
  late final _message = TextEditingController(text: widget.initial?.message);
  late Category? _category = widget.initial?.category;
  late String? _draftId = widget.initial?.id;
  late final _recipientName = TextEditingController(text: _initialOther?.name);
  late final _recipientEmail = TextEditingController(text: _initialOther?.email);
  late var _recipient = switch (widget.initial?.recipient) {
    null => _RecipientChoice.none,
    Recipient(isSelf: true) => _RecipientChoice.self,
    _ => _RecipientChoice.someoneElse,
  };
  Map<String, String> _recipientErrors = const {};
  late String? _coverUrl = widget.initial?.coverUrl;
  double? _uploadProgress;
  String? _coverError;
  late final _photos = [...?widget.initial?.photos];
  final _photoText = <String, (TextEditingController, TextEditingController)>{};
  final _localBytes = <String, Uint8List>{};
  final _uploads = <_Upload>[];
  late DateTime? _openingDate = widget.initial?.openingDate;
  late var _sealed = widget.initial?.isSealed ?? false;
  var _aiAssisted = false;
  Object? _error;

  Recipient? get _initialOther => widget.initial?.recipient?.isSelf == false ? widget.initial!.recipient : null;
  var _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _label.dispose();
    _message.dispose();
    _recipientName.dispose();
    _recipientEmail.dispose();
    for (final (caption, description) in _photoText.values) {
      caption.dispose();
      description.dispose();
    }
    super.dispose();
  }

  DraftController get _controller => ref.read(draftControllerProvider(widget.id).notifier);

  /// True when everything was saved.
  var _savedNote = false;

  /// Save draft: the same save, plus a "Saved." toast and inline live text (C-24).
  Future<void> _saveDraft() async {
    final ok = await _save();
    if (!mounted) return;
    setState(() => _savedNote = ok);
    if (ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved.')));
  }

  Future<bool> _save() async {
    setState(() {
      _saving = true;
      _savedNote = false;
    });
    var error = await _controller.save(
      DraftInput(
        title: _title.text,
        category: _category,
        customLabel: _label.text,
        message: _message.text,
        openingDate: _openingDate,
        aiAssisted: _aiAssisted,
      ),
    );
    // A half-filled Recipient keeps the rest of the Draft and stays unsaved, with inline errors.
    final name = _recipientName.text.trim(), email = _recipientEmail.text.trim();
    final recipientErrors = <String, String>{
      if (_recipient == _RecipientChoice.someoneElse && name.isEmpty) 'recipientName': 'Enter a name.',
      if (_recipient == _RecipientChoice.someoneElse && !_email.hasMatch(email)) 'recipientEmail': 'Enter a valid email.',
    };
    if (error == null && recipientErrors.isEmpty) {
      error = await _controller.saveRecipient(switch (_recipient) {
        _RecipientChoice.none => null,
        _RecipientChoice.self => const RecipientInput.self(),
        _RecipientChoice.someoneElse => RecipientInput.someoneElse(name, email),
      });
      if (error case ValidationError(code: 'RECIPIENT_IS_OWNER')) {
        recipientErrors['recipientEmail'] = messageFor(error);
        error = null;
      }
    }
    error ??= await _saveCaptions();
    if (!mounted) return false;
    setState(() {
      _saving = false;
      _error = error;
      _recipientErrors = recipientErrors;
      _sealed = _sealed || error is NotDraftError; // stale tab: unsaved edits are dropped
    });
    final saved = ref.read(draftControllerProvider(widget.id)).value;
    if (error == null && _draftId == null && saved != null) {
      _draftId = saved.id;
      // From now on the URL names the saved Draft; reloads open it.
      context.replace('/capsules/${saved.id}/edit');
    }
    return error == null && recipientErrors.isEmpty;
  }

  Future<Object?> _saveCaptions() async {
    for (final photo in _photos) {
      final (caption, description) = _textFor(photo);
      if (caption.text == (photo.caption ?? '') && description.text == (photo.description ?? '')) continue;
      final error = await _controller.updatePhoto(photo.id, caption.text, description.text);
      if (error != null) return error;
    }
    return null;
  }

  (TextEditingController, TextEditingController) _textFor(PhotoItem p) =>
      _photoText.putIfAbsent(p.id, () => (TextEditingController(text: p.caption), TextEditingController(text: p.description)));

  /// Invalid files get their reason; valid ones upload, at most [_parallelUploads] at a time.
  Future<void> _addPhotos() async {
    final files = await ref.read(imagesPickerProvider)();
    if (files.isEmpty || !mounted) return;
    if (_draftId == null) await _save(); // Photos need a saved Draft
    if (_draftId == null || !mounted) return;
    var slots = _maxPhotos - _photos.length - _uploads.where((u) => u.reason == null && !u.done).length;
    final batch = [
      for (final f in files)
        _Upload(f, switch (imageRejection(f)) {
          final rejected? => messageFor(rejected),
          null when slots-- <= 0 => messageFor(const FileRejectedError(FileRejectReason.limitReached)),
          null => null,
        }),
    ];
    setState(() => _uploads.addAll(batch));
    final queue = batch.where((u) => u.reason == null).toList();
    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final upload = queue.removeAt(0);
        try {
          final photo = await _controller.addPhoto(upload.image, (p) => mounted ? setState(() => upload.progress = p) : null);
          _localBytes[photo.id] = upload.image.bytes;
          if (mounted) {
            setState(() {
              upload.done = true;
              _photos.add(photo);
            });
          }
        } catch (e) {
          if (mounted) setState(() => upload.reason = messageFor(appErrorFrom(e)));
        }
      }
    }

    await Future.wait([for (var i = 0; i < _parallelUploads; i++) worker()]);
  }

  Widget _photosSection(TextTheme text) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text('Photos (${_photos.length} / $_maxPhotos)', style: text.labelMedium),
          for (final u in _uploads.where((u) => !u.done))
            u.reason != null
                ? Text('${u.image.name}: ${u.reason}', style: text.bodyMedium!.copyWith(color: AppColors.error))
                : Row(spacing: AppSpacing.sm, children: [
                    Flexible(child: Text(u.image.name, style: text.bodyMedium)),
                    Expanded(child: LinearProgressIndicator(value: u.progress)),
                  ]),
          for (final photo in _photos)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
                  child: SizedBox.square(
                    dimension: AppSpacing.xxxxl,
                    child: _localBytes[photo.id] != null
                        ? Image.memory(_localBytes[photo.id]!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder())
                        : Image.network(photo.url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder()),
                  ),
                ),
                Expanded(
                  child: Column(children: [
                    TextField(controller: _textFor(photo).$1, maxLength: 150, decoration: const InputDecoration(labelText: 'Caption')),
                    TextField(controller: _textFor(photo).$2, maxLength: 500, maxLines: null, decoration: const InputDecoration(labelText: 'Description')),
                  ]),
                ),
              ],
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: _photos.length < _maxPhotos ? _addPhotos : null, child: const Text('Add photos')),
          ),
        ],
      );

  Future<void> _seal() async {
    if (!await _save() || !mounted) return;
    final other = _recipient == _RecipientChoice.someoneElse ? _recipientEmail.text.trim().toLowerCase() : null;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Seal this capsule?',
      message: "You won't be able to change it after sealing.${other == null ? '' : "\n\nTimeCapsule won't contact $other. Make sure they know."}",
      confirmLabel: 'Seal',
    );
    if (!confirmed || !mounted) return;
    final error = await _controller.seal();
    if (!mounted) return;
    setState(() {
      _error = error;
      _sealed = error == null || error is NotDraftError;
    });
    if (error == null && _recipient == _RecipientChoice.someoneElse) {
      await showInviteDialog(context, ref,
          recipientName: _recipientName.text.trim(), recipientEmail: other!, ownerName: ref.read(draftControllerProvider(widget.id)).value?.ownerName ?? widget.initial?.ownerName ?? '');
    }
  }

  Future<void> _writeWithAi() async {
    final text = await context.push<String>('/ai-assistant');
    if (text == null || !mounted) return;
    setState(() {
      _message.text = text;
      _aiAssisted = true;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = today.add(const Duration(days: 1));
    // The server checks again against "today" in the Home Time Zone.
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: DateTime(today.year + 10, today.month, today.day),
      initialDate: _openingDate != null && !_openingDate!.isBefore(first) ? _openingDate! : first,
    );
    if (date != null) setState(() => _openingDate = date);
  }

  Future<void> _pickCover() async {
    final image = await ref.read(imagePickerProvider)();
    if (image == null || !mounted) return;
    if (imageRejection(image) case final rejected?) return setState(() => _coverError = messageFor(rejected));
    if (_draftId == null) await _save(); // a cover needs a saved Draft
    if (_draftId == null || !mounted) return;
    setState(() {
      _uploadProgress = 0;
      _coverError = null;
    });
    final error = await _controller.uploadCover(image, (p) => mounted ? setState(() => _uploadProgress = p) : null);
    if (!mounted) return;
    setState(() {
      _uploadProgress = null;
      _coverError = error == null ? null : messageFor(error);
      if (error == null) _coverUrl = ref.read(draftControllerProvider(widget.id)).value?.coverUrl;
    });
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this draft?',
      message: 'The draft and everything in it will be gone for good.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final error = await _controller.delete();
    if (!mounted) return;
    if (error == null) return context.go('/');
    setState(() => _error = error);
  }

  String? _fieldError(String field, String limitText) => switch (_error) {
        ValidationError(code: 'MISSING_FIELDS', :final fields) when fields.contains(field) => 'Required to seal.',
        ValidationError(code: 'INVALID_OPENING_DATE') when field == 'openingDate' => 'Choose a date from tomorrow up to 10 years ahead.',
        ValidationError(code: 'MISSING_FIELDS' || 'INVALID_OPENING_DATE') => null,
        ValidationError(:final fields) when fields.contains(field) => limitText,
        _ => null,
      };

  Widget _sealedView(TextTheme text) {
    final draft = ref.watch(draftControllerProvider(widget.id)).value;
    final date = draft?.openingDate ?? _openingDate;
    final onNight = text.bodyLarge!.copyWith(color: AppColors.starlight);
    return Container(
      key: const Key('sealed-card'),
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: const BoxDecoration(gradient: AppGradients.night, borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog)), boxShadow: AppShadows.raised),
      child: Column(spacing: AppSpacing.lg, children: [
        const CircleAvatar(radius: 36, backgroundColor: AppColors.petal, child: Icon(Icons.lock_rounded, size: 32, color: AppColors.midnight)),
        Text('Sealed', style: text.labelLarge!.copyWith(color: AppColors.petal, letterSpacing: 1.2)),
        Semantics(header: true, child: Text(draft?.title ?? _title.text, textAlign: TextAlign.center, style: text.headlineMedium!.copyWith(color: AppColors.surface))),
        if (_error is NotDraftError) Semantics(liveRegion: true, child: Text(messageFor(_error!), style: onNight)),
        Text(
          date == null ? 'This capsule is sealed.' : 'This capsule is sealed. It opens on ${MaterialLocalizations.of(context).formatFullDate(date)}.',
          textAlign: TextAlign.center,
          style: onNight,
        ),
        Text('Until then, keep dreaming…', style: scriptTextStyle.copyWith(color: AppColors.petal)),
        Wrap(alignment: WrapAlignment.center, spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
          if (_draftId case final id?) FilledButton(onPressed: () => context.go('/capsules/$id'), child: const Text('View capsule')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.surface),
            onPressed: () => context.go('/'),
            child: const Text('Done'),
          ),
        ]),
      ]),
    );
  }

  Widget _counted(TextEditingController c, String label, int max, String field, {int? minLines}) => ValueListenableBuilder(
        valueListenable: c,
        builder: (context, value, _) => TextField(
          controller: c,
          minLines: minLines,
          maxLines: minLines == null ? 1 : null,
          maxLength: max,
          decoration: InputDecoration(
            labelText: label,
            alignLabelWithHint: minLines != null,
            errorText: _fieldError(field, 'Use at most $max characters.'),
            counter: CharacterCounter(length: value.text.length, max: max),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final error = _error;
    final missing = error is ValidationError && error.code == 'MISSING_FIELDS' ? error.fields : const <String>[];
    if (_sealed) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth), child: _sealedView(text))),
      );
    }
    final wide = MediaQuery.sizeOf(context).width >= expandedMin;
    // A Material (not a coloured box) so radio rows can paint their ink.
    Widget section(List<Widget> children) => DecoratedBox(
          decoration: const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.card),
          child: Material(
            color: AppColors.surface,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.lg, children: children),
            ),
          ),
        );

    final cover = Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.sm, children: [
      ClipRRect(
        key: const Key('editor-cover'),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.dialog)),
        child: AspectRatio(
          aspectRatio: wide ? 4 / 3.2 : AppSizes.coverAspect,
          child: _coverUrl == null
              // The empty box is the upload button (mobile design).
              ? Material(
                  child: Ink(
                    decoration: const BoxDecoration(gradient: AppGradients.blush),
                    child: InkWell(
                      onTap: _uploadProgress == null ? _pickCover : null,
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: AppSpacing.sm, children: [
                        const CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.surface,
                          child: Icon(Icons.photo_camera_outlined, color: AppColors.primaryStrong),
                        ),
                        Text('Upload a cover photo', style: text.titleSmall!.copyWith(color: AppColors.heading)),
                        Text('JPG, PNG or WebP, up to 10 MB', style: text.labelMedium),
                      ]),
                    ),
                  ),
                )
              : Image.network(_coverUrl!, fit: BoxFit.cover, semanticLabel: 'Cover image', errorBuilder: (_, _, _) => const CoverPlaceholder()),
        ),
      ),
      if (_uploadProgress case final p?) LinearProgressIndicator(value: p),
      if (_coverError ?? (missing.contains('cover') ? 'Add a cover to seal.' : null) case final e?)
        Semantics(liveRegion: true, child: Text(e, style: text.bodyMedium!.copyWith(color: AppColors.error))),
      if (_coverUrl != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _uploadProgress == null ? _pickCover : null,
            icon: const Icon(Icons.photo_camera_rounded),
            label: const Text('Replace cover'),
          ),
        ),
    ]);

    final words = section([
      _counted(_title, 'Title', Limits.title, 'title'),
      Text('Category', style: text.labelMedium),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final c in Category.values)
            ChoiceChip(label: Text(c.label), selected: _category == c, onSelected: (on) => setState(() => _category = on ? c : null)),
        ],
      ),
      if (missing.contains('category')) Text('Choose a category to seal.', style: text.labelMedium!.copyWith(color: AppColors.error)),
      if (_category == Category.other) _counted(_label, 'Custom label', Limits.customLabel, 'customLabel'),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.tonalIcon(
          style: AppButtonStyles.secondary,
          onPressed: _writeWithAi,
          icon: const Icon(Icons.auto_awesome_rounded, size: AppSizes.iconDense),
          label: const Text('Write with AI'),
        ),
      ),
      _counted(_message, 'Message', Limits.message, 'message', minLines: 8),
    ]);

    final when = section([
      Text('When and who', style: text.titleLarge),
      Text('Opening date', style: text.labelMedium),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          if (_openingDate case final d?) Text(MaterialLocalizations.of(context).formatFullDate(d), style: text.bodyLarge),
          TextButton(onPressed: _pickDate, child: Text(_openingDate == null ? 'Choose opening date' : 'Change date')),
        ],
      ),
      if (_fieldError('openingDate', '') case final e?) Text(e, style: text.labelMedium!.copyWith(color: AppColors.error)),
      Text('Recipient', style: text.labelMedium),
      RadioGroup<_RecipientChoice>(
        groupValue: _recipient,
        onChanged: (v) => setState(() => _recipient = v ?? _RecipientChoice.none),
        child: Column(children: [
          for (final (choice, label) in const [
            (_RecipientChoice.none, 'Not yet'),
            (_RecipientChoice.self, 'Myself'),
            (_RecipientChoice.someoneElse, 'Someone else'),
          ])
            RadioListTile<_RecipientChoice>(value: choice, title: Text(label), contentPadding: EdgeInsets.zero, dense: true),
        ]),
      ),
      if (missing.contains('recipient')) Text('Choose a recipient to seal.', style: text.labelMedium!.copyWith(color: AppColors.error)),
      if (_recipient == _RecipientChoice.someoneElse) ...[
        TextField(
          controller: _recipientName,
          maxLength: 80,
          decoration: InputDecoration(labelText: 'Recipient name', errorText: _recipientErrors['recipientName']),
        ),
        TextField(
          controller: _recipientEmail,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: 'Recipient email', errorText: _recipientErrors['recipientEmail']),
        ),
      ],
    ]);

    final actions = Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.sm, children: [
      Flexible(child: FilledButton(style: AppButtonStyles.secondary, onPressed: _saving ? null : _saveDraft, child: const Text('Save draft'))),
      if (_draftId != null)
        Flexible(child: FilledButton.icon(onPressed: _saving ? null : _seal, icon: const Icon(Icons.lock_rounded), label: const Text('Seal capsule'))),
    ]);

    final form = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, wide ? AppSpacing.xxxl : AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              Row(children: [
                Expanded(
                  child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: AppSpacing.sm, runSpacing: AppSpacing.xs, children: [
                    Semantics(header: true, child: Text(_draftId == null ? 'New capsule' : 'Edit draft', style: text.headlineMedium)),
                    Container(
                      key: const Key('draft-chip'),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                      decoration: const ShapeDecoration(shape: StadiumBorder(side: BorderSide(color: AppColors.primaryStrong)), color: AppColors.surface),
                      child: Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
                        const Icon(Icons.edit_outlined, size: 14, color: AppColors.primaryStrong),
                        Text('Draft', style: text.labelMedium!.copyWith(color: AppColors.primaryStrong)),
                      ]),
                    ),
                  ]),
                ),
                if (wide) actions,
              ]),
              if (error is OfflineError)
                MaterialBanner(
                  backgroundColor: AppColors.warningContainer,
                  content: Text("You're offline. Your text is kept here; try again when you're back.",
                      style: text.bodyMedium!.copyWith(color: AppColors.onWarningContainer)),
                  actions: [TextButton(onPressed: _save, child: const Text('Retry'))],
                )
              else if (error != null && error is! ValidationError)
                Semantics(liveRegion: true, child: Text(messageFor(error), style: text.bodyMedium!.copyWith(color: AppColors.error))),
              if (_savedNote) Semantics(liveRegion: true, child: Text('Saved.', style: text.bodyMedium!.copyWith(color: AppColors.success))),
              if (wide)
                Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.xl, children: [
                  Expanded(flex: 5, child: cover),
                  Expanded(flex: 6, child: words),
                ])
              else ...[cover, words],
              if (wide)
                Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.xl, children: [
                  Expanded(flex: 5, child: section([_photosSection(text)])),
                  Expanded(flex: 6, child: when),
                ])
              else ...[section([_photosSection(text)]), when],
              if (_draftId != null) Center(child: TextButton(onPressed: _delete, child: const Text('Delete draft'))),
            ],
          ),
        ),
      ),
    );
    if (wide) return form;
    // Phones: the two main actions stay within reach in a sticky bar.
    return Column(children: [
      Expanded(child: form),
      Material(
        color: AppColors.surface,
        elevation: 0,
        child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(AppSpacing.md), child: Center(child: actions))),
      ),
    ]);
  }
}
