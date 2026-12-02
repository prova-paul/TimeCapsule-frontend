import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/files/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/dates.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/capsule_card.dart';
import '../../../core/widgets/character_counter.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/invite_message.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/status_badge.dart';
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
      body: switch (draft) {
        AsyncData(:final value) => _EditorForm(id: id, initial: value),
        AsyncError(:final error) => Column(children: [
            PageHeader(title: Text(id == null ? 'New capsule' : 'Edit capsule')),
            Expanded(child: Center(child: Text(messageFor(error)))),
          ]),
        _ => const Center(child: CircularProgressIndicator()),
      },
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

class _EditorFormState extends ConsumerState<_EditorForm> with WidgetsBindingObserver {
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
  var _selectedPhoto = 0;
  late DateTime? _openingDate = widget.initial?.openingDate;
  late String? _openingTime = widget.initial?.openingTime; // HH:MM; null = midnight (ADR-0017)
  late var _sealed = widget.initial?.isSealed ?? false;
  var _aiAssisted = false;
  Object? _error;

  Recipient? get _initialOther => widget.initial?.recipient?.isSelf == false ? widget.initial!.recipient : null;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  // The Scaffold hides the keyboard inset from its body, so the view's own metrics tell when it opens.
  @override
  void didChangeMetrics() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

  /// [openSaved]: once a new Draft is saved, switch the URL to it (Seal does that itself after its dialog).
  Future<bool> _save({bool openSaved = true}) async {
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
        openingTime: _openingTime,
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
    if (error == null && _draftId == null && saved != null && openSaved) {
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

  Widget _photoImage(PhotoItem p) => _localBytes[p.id] != null
      ? Image.memory(_localBytes[p.id]!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder())
      : Image.network(p.url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const CoverPlaceholder());

  /// The demo's Photos card: a 3-column grid with a dashed upload tile, then the selected photo's caption editor.
  Widget _photosSection(TextTheme text) {
    final selected = _photos.isEmpty ? null : _photos[_selectedPhoto.clamp(0, _photos.length - 1)];
    const tileRadius = BorderRadius.all(Radius.circular(AppRadius.control));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Semantics(
          header: true,
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, spacing: AppSpacing.sm, children: [
            Text('Photos', style: _subHeading(text)),
            Text('${_photos.length} of $_maxPhotos', style: helpTextStyle.copyWith(fontWeight: FontWeight.w500)),
          ]),
        ),
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (i, photo) in _photos.indexed)
              Semantics(
                button: true,
                selected: photo == selected,
                label: 'Photo ${i + 1}${photo.caption?.isNotEmpty ?? false ? ': ${photo.caption}' : ''}',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => setState(() => _selectedPhoto = i),
                  child: Container(
                    foregroundDecoration: photo == selected
                        ? BoxDecoration(borderRadius: tileRadius, border: Border.all(color: AppColors.rose500, width: 3, strokeAlign: BorderSide.strokeAlignOutside))
                        : null,
                    child: ClipRRect(
                      borderRadius: tileRadius,
                      child: Stack(fit: StackFit.expand, children: [
                        _photoImage(photo),
                        if (photo.caption?.isNotEmpty ?? false)
                          Align(
                            alignment: Alignment.bottomLeft,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.midnight.withValues(alpha: 0), AppColors.midnight.withValues(alpha: .6)])),
                              child: Text(photo.caption!, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelSmall!.copyWith(fontSize: 11, height: 14 / 11, color: AppColors.surface)),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
            // The demo's `.upload` tile.
            Material(
              color: AppColors.secondary,
              shape: RoundedRectangleBorder(borderRadius: tileRadius, side: const BorderSide(color: AppColors.rose300, width: 1.5)),
              child: InkWell(
                customBorder: const RoundedRectangleBorder(borderRadius: tileRadius),
                onTap: _photos.length < _maxPhotos ? _addPhotos : null,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 6, children: [
                  const AppIcon(AppIcons.upload, size: 22, color: AppColors.primaryStrong),
                  Text('Add photos', style: text.labelSmall!.copyWith(fontWeight: FontWeight.w600, color: AppColors.primaryStrong)),
                ]),
              ),
            ),
          ],
        ),
        for (final u in _uploads.where((u) => !u.done))
          u.reason != null
              ? Text('${u.image.name}: ${u.reason}', style: text.bodyMedium!.copyWith(color: AppColors.error))
              : Row(spacing: AppSpacing.sm, children: [
                  Flexible(child: Text(u.image.name, style: text.bodyMedium)),
                  Expanded(child: LinearProgressIndicator(value: u.progress)),
                ]),
        if (selected != null)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.all(Radius.circular(AppSpacing.lg))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.md, children: [
              ClipRRect(borderRadius: const BorderRadius.all(Radius.circular(10)), child: SizedBox.square(dimension: 60, child: _photoImage(selected))),
              Expanded(
                child: Column(spacing: 10, children: [
                  _counted(_textFor(selected).$1, 'Caption', 150, 'caption', key: ValueKey('caption-${selected.id}')),
                  _counted(_textFor(selected).$2, 'Description', 500, 'description', minLines: 2, key: ValueKey('description-${selected.id}')),
                ]),
              ),
            ]),
          ),
      ],
    );
  }

  TextStyle _subHeading(TextTheme text) => text.titleLarge!.copyWith(fontSize: 19, height: 24 / 19);

  Future<void> _seal() async {
    // A new capsule is saved here without switching the URL (that would rebuild this screen mid-seal).
    final isNew = _draftId == null;
    final saved = await _save(openSaved: !isNew);
    if (!mounted) return;
    final id = ref.read(draftControllerProvider(widget.id)).value?.id;
    if (!saved) {
      if (isNew && id != null) context.replace('/capsules/$id/edit');
      return;
    }
    await _confirmAndSeal();
    if (!mounted || !isNew || id == null) return;
    // Like the demo: a new capsule opens its Capsule page once sealed, or its saved Draft if not.
    context.replace(_sealed ? '/capsules/$id' : '/capsules/$id/edit');
  }

  Future<void> _confirmAndSeal() async {
    final other = _recipient == _RecipientChoice.someoneElse ? _recipientEmail.text.trim().toLowerCase() : null;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Seal this capsule?',
      message: "You won't be able to change it after sealing.${other == null ? '' : "\n\nTimeCapsule won't contact $other. Make sure they know."}",
      confirmLabel: 'Seal',
      icon: AppIcons.lock,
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
    final first = today; // any future moment (ADR-0017); a time already passed today is refused at sealing
    // The server checks again against "now" in the Home Time Zone.
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: DateTime(today.year + 10, today.month, today.day),
      initialDate: _openingDate != null && !_openingDate!.isBefore(first) ? _openingDate! : first,
    );
    if (date != null) setState(() => _openingDate = date);
  }

  Future<void> _pickTime() async {
    final parts = (_openingTime ?? '09:00').split(':');
    final time = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])));
    if (time != null) setState(() => _openingTime = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}');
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
        ValidationError(code: 'INVALID_OPENING_DATE') when field == 'openingDate' => 'Choose a future date and time, up to 10 years ahead.',
        ValidationError(code: 'MISSING_FIELDS' || 'INVALID_OPENING_DATE') => null,
        ValidationError(:final fields) when fields.contains(field) => limitText,
        _ => null,
      };

  Widget _sealedView(TextTheme text) {
    final draft = ref.watch(draftControllerProvider(widget.id)).value;
    final date = draft?.openingDate ?? _openingDate;
    final time = draft?.openingTime ?? _openingTime;
    final onNight = text.bodyLarge!.copyWith(color: AppColors.starlight);
    return Container(
      key: const Key('sealed-card'),
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: const BoxDecoration(gradient: AppGradients.night, borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog)), boxShadow: AppShadows.raised),
      child: Column(spacing: AppSpacing.lg, children: [
        const CircleAvatar(radius: 36, backgroundColor: AppColors.petal, child: AppIcon(AppIcons.lock, size: 32, color: AppColors.midnight)),
        Text('Sealed', style: text.labelLarge!.copyWith(color: AppColors.petal, letterSpacing: 1.2)),
        Semantics(header: true, child: Text(draft?.title ?? _title.text, textAlign: TextAlign.center, style: text.headlineMedium!.copyWith(color: AppColors.surface))),
        if (_error is NotDraftError) Semantics(liveRegion: true, child: Text(messageFor(_error!), style: onNight)),
        Text(
          date == null ? 'This capsule is sealed.' : 'This capsule is sealed. It opens on ${longDate(date)}${time == null ? '' : ' at $time'}.',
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

  /// A label above its field (the demo's `.field`); the field keeps the label as its accessible name.
  Widget _counted(TextEditingController c, String label, int max, String field,
          {int? minLines, String? hint, bool letter = false, bool reserveCounter = false, Widget? trailing, Key? key}) =>
      LabeledField(
        key: key,
        label: label,
        trailing: trailing,
        child: ValueListenableBuilder(
          valueListenable: c,
          builder: (context, value, _) {
            final theme = Theme.of(context).inputDecorationTheme;
            final letterStyle = messageTextStyle.copyWith(fontSize: 17, height: 30 / 17);
            return Semantics(
              label: label,
              child: TextField(
                controller: c,
                minLines: minLines,
                maxLines: minLines == null ? 1 : null,
                maxLength: max,
                style: letter ? letterStyle : null,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: letter ? letterStyle.copyWith(color: AppColors.textSecondary) : null,
                  errorText: _fieldError(field, 'Use at most $max characters.'),
                  counter: CharacterCounter(length: value.text.length, max: max, reserveLine: reserveCounter),
                  enabledBorder: letter ? _RuledBorder.of(theme.enabledBorder) : null,
                  focusedBorder: letter ? _RuledBorder.of(theme.focusedBorder) : null,
                  errorBorder: letter ? _RuledBorder.of(theme.errorBorder) : null,
                  focusedErrorBorder: letter ? _RuledBorder.of(theme.focusedErrorBorder) : null,
                ),
              ),
            );
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final error = _error;
    final missing = error is ValidationError && error.code == 'MISSING_FIELDS' ? error.fields : const <String>[];
    if (_sealed) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth), child: _sealedView(text))),
        ),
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
              padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.lg, children: children),
            ),
          ),
        );
    Widget fieldError(String message) => Semantics(
          liveRegion: true,
          child: Row(spacing: 6, children: [
            const AppIcon(AppIcons.x, size: 16, color: AppColors.error),
            Expanded(child: Text(message, style: text.bodyMedium!.copyWith(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w500, color: AppColors.error))),
          ]),
        );

    final cover = Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.sm, children: [
      DecoratedBox(
        decoration: const BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.card),
        child: ClipRRect(
          key: const Key('editor-cover'),
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
          child: AspectRatio(
            aspectRatio: wide ? 4 / 3.2 : 16 / 11,
            child: _coverUrl == null
                // The empty box is the upload button (mobile design).
                ? Material(
                    child: Ink(
                      decoration: const BoxDecoration(gradient: AppGradients.blush),
                      child: InkWell(
                        onTap: _uploadProgress == null ? _pickCover : null,
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 10, children: [
                          const DecoratedBox(
                            decoration: BoxDecoration(color: AppColors.surface, shape: BoxShape.circle, boxShadow: AppShadows.card),
                            child: SizedBox.square(dimension: 56, child: Center(child: AppIcon(AppIcons.camera, color: AppColors.primary))),
                          ),
                          Column(children: [
                            Text('Upload a cover photo', style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w500, color: AppColors.heading)),
                            Text('JPG, PNG or WebP, up to 10 MB', style: helpTextStyle),
                          ]),
                        ]),
                      ),
                    ),
                  )
                : Stack(fit: StackFit.expand, children: [
                    Image.network(_coverUrl!, fit: BoxFit.cover, semanticLabel: 'Cover image', errorBuilder: (_, _, _) => const CoverPlaceholder()),
                    // The demo's lower-half shade under the Change cover button.
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [.5, 1],
                            colors: [AppColors.midnight.withValues(alpha: 0), AppColors.midnight.withValues(alpha: .4)],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 14,
                      child: Center(
                        child: FilledButton.icon(
                          style: AppButtonStyles.small.merge(AppButtonStyles.secondary).copyWith(
                                backgroundColor: WidgetStatePropertyAll(AppColors.surface.withValues(alpha: .92)),
                                foregroundColor: const WidgetStatePropertyAll(AppColors.heading),
                                side: const WidgetStatePropertyAll(BorderSide.none),
                              ),
                          onPressed: _uploadProgress == null ? _pickCover : null,
                          icon: const AppIcon(AppIcons.camera, size: 18),
                          label: const Text('Change cover'),
                        ),
                      ),
                    ),
                  ]),
          ),
        ),
      ),
      if (_uploadProgress case final p?) LinearProgressIndicator(value: p),
      if (_coverError ?? (missing.contains('cover') ? 'Add a cover to seal.' : null) case final e?) fieldError(e),
    ]);

    final words = section([
      _counted(_title, 'Title', Limits.title, 'title', hint: 'Give your capsule a title', reserveCounter: true),
      Semantics(
        container: true,
        label: 'Category',
        child: LabeledField(
          label: 'Category',
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final c in Category.values)
                ChoiceChip(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, label: Text(c.label), selected: _category == c, onSelected: (on) => setState(() => _category = on ? c : null)),
            ],
          ),
        ),
      ),
      if (missing.contains('category')) fieldError('Choose a category to seal.'),
      if (_category == Category.other) _counted(_label, 'Custom label', Limits.customLabel, 'customLabel', hint: 'For example: Travel'),
      _counted(
        _message,
        'Message',
        Limits.message,
        'message',
        minLines: 6,
        letter: true,
        reserveCounter: true,
        hint: 'Write something special…',
        trailing: FilledButton.icon(
          style: AppButtonStyles.small.merge(AppButtonStyles.soft),
          onPressed: _writeWithAi,
          icon: const AppIcon(AppIcons.sparkle, size: 18),
          label: const Text('Write with AI'),
        ),
      ),
    ]);

    final date = _openingDate;
    final when = section([
      Semantics(header: true, child: Text('When and who', style: _subHeading(text))),
      LabeledField(
        label: 'Opening date',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
          // Opens the date picker; looks like the demo's date input with a calendar icon.
          Semantics(
            button: true,
            label: 'Opening date',
            value: date == null ? null : longDate(date),
            excludeSemantics: true,
            child: InkWell(
              key: const Key('opening-date'),
              onTap: _pickDate,
              borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
              child: InputDecorator(
                isEmpty: date == null,
                decoration: InputDecoration(
                  hintText: 'Choose a date',
                  prefixIcon: const AppIcon(AppIcons.calendar, size: 20),
                  errorText: _fieldError('openingDate', ''),
                ),
                child: Text(date == null ? '' : longDate(date), style: text.bodyLarge!.copyWith(fontSize: 15)),
              ),
            ),
          ),
          // shortcut: the Home Time Zone name lives in the profile feature, so it is not named here.
          Text(date == null ? 'It opens at midnight in your Home Time Zone.' : 'Opens ${weekdayDate(date)} at ${_openingTime ?? '00:00'} in your Home Time Zone.', style: helpTextStyle),
        ]),
      ),
      LabeledField(
        label: 'Opening time',
        child: Semantics(
          button: true,
          label: 'Opening time',
          value: _openingTime ?? '00:00',
          excludeSemantics: true,
          child: InkWell(
            key: const Key('opening-time'),
            onTap: _pickTime,
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.control)),
            child: InputDecorator(
              decoration: const InputDecoration(prefixIcon: AppIcon(AppIcons.clock, size: 20)),
              child: Text(_openingTime ?? '00:00 (midnight)', style: text.bodyLarge!.copyWith(fontSize: 15)),
            ),
          ),
        ),
      ),
      LabeledField(
        label: 'Recipient',
        child: RadioGroup<_RecipientChoice>(
          groupValue: _recipient,
          onChanged: (v) => setState(() => _recipient = v ?? _RecipientChoice.none),
          child: Column(spacing: 2, children: [
            for (final (choice, label) in const [
              (_RecipientChoice.none, 'Not yet'),
              (_RecipientChoice.self, 'Myself'),
              (_RecipientChoice.someoneElse, 'Someone else'),
            ])
              RadioListTile<_RecipientChoice>(
                value: choice,
                title: Text(label, style: text.bodyLarge!.copyWith(fontSize: 15)),
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity.compact,
                horizontalTitleGap: AppSpacing.xs,
              ),
          ]),
        ),
      ),
      if (missing.contains('recipient')) fieldError('Choose a recipient to seal.'),
      if (_recipient == _RecipientChoice.someoneElse) ...[
        LabeledField(
          label: 'Recipient name',
          child: Semantics(
            label: 'Recipient name',
            child: TextField(controller: _recipientName, maxLength: 80, decoration: InputDecoration(counterText: '', errorText: _recipientErrors['recipientName'])),
          ),
        ),
        LabeledField(
          label: 'Recipient email',
          child: Semantics(
            label: 'Recipient email',
            child: TextField(
              controller: _recipientEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(errorText: _recipientErrors['recipientEmail']),
            ),
          ),
        ),
      ],
    ]);

    final save = FilledButton(style: AppButtonStyles.secondary, onPressed: _saving ? null : _saveDraft, child: const Text('Save draft'));
    final seal = FilledButton.icon(onPressed: _saving ? null : _seal, icon: const AppIcon(AppIcons.lock, size: 18), label: const Text('Seal capsule'));

    final status = <Widget>[
      if (error is OfflineError)
        MaterialBanner(
          backgroundColor: AppColors.warningContainer,
          content: Text("You're offline. Your text is kept here; try again when you're back.", style: text.bodyMedium!.copyWith(color: AppColors.onWarningContainer)),
          actions: [TextButton(onPressed: _save, child: const Text('Retry'))],
        )
      else if (error != null && error is! ValidationError)
        Semantics(liveRegion: true, child: Text(messageFor(error), style: text.bodyMedium!.copyWith(color: AppColors.error))),
      if (_savedNote) Semantics(liveRegion: true, child: Text('Saved.', style: text.bodyMedium!.copyWith(color: AppColors.success))),
    ];
    final photos = section([_photosSection(text)]);
    final delete = _draftId == null
        ? null
        : Center(
            child: TextButton.icon(
              style: AppButtonStyles.dangerText,
              onPressed: _delete,
              icon: const AppIcon(AppIcons.trash, size: 18),
              label: const Text('Delete draft'),
            ),
          );

    final header = PageHeader(
      title: Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.sm, children: [
        Flexible(child: Text(_draftId == null ? 'New capsule' : 'Edit capsule', overflow: TextOverflow.ellipsis)),
        const StatusBadge(key: Key('draft-chip'), status: BadgeStatus.draft, outlined: true),
      ]),
      trailing: wide ? Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.sm, children: [save, seal]) : null,
    );

    if (wide) {
      return Column(children: [
        header,
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxxl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.lg, children: [
                  ...status,
                  Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.xl, children: [
                    Expanded(flex: 5, child: cover),
                    Expanded(flex: 6, child: words),
                  ]),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.xl, children: [
                    Expanded(flex: 5, child: photos),
                    Expanded(flex: 6, child: when),
                  ]),
                  ?delete,
                ]),
              ),
            ),
          ),
        ),
      ]);
    }

    // Phones: the demo's `.actbar` floats 12 px from the sides and 14 px from the bottom.
    return Stack(children: [
      Column(children: [
        header,
        Expanded(
          child: SingleChildScrollView(
            // + the system bar: the action bar sits above it (its SafeArea).
            padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 120 + MediaQuery.paddingOf(context).bottom),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 18, children: [...status, cover, words, photos, when, ?delete]),
          ),
        ),
      ]),
      // While the keyboard is up the bar would ride on it and cover the field being typed in.
      if (View.of(context).viewInsets.bottom == 0)
      Positioned(
        left: AppSpacing.md,
        right: AppSpacing.md,
        bottom: 14,
        child: SafeArea(
          top: false,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: .96),
              borderRadius: const BorderRadius.all(Radius.circular(26)),
              boxShadow: AppShadows.floating,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(spacing: 10, children: [Expanded(child: save), Expanded(child: seal)]),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// The demo's `.input.letter` rules: a 1 px line at the foot of each 30 px text line, painted with the
/// border (above the fill, under the text) so they stay inside the box.
class _RuledBorder extends OutlineInputBorder {
  const _RuledBorder({super.borderSide, super.borderRadius});

  _RuledBorder.of(InputBorder? b) : this(borderSide: b?.borderSide ?? const BorderSide(), borderRadius: (b as OutlineInputBorder?)?.borderRadius ?? BorderRadius.zero);

  @override
  _RuledBorder copyWith({BorderSide? borderSide, BorderRadius? borderRadius, double? gapPadding}) =>
      _RuledBorder(borderSide: borderSide ?? this.borderSide, borderRadius: borderRadius ?? this.borderRadius);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => switch (super.lerpFrom(a, t)) { final OutlineInputBorder o => _RuledBorder.of(o), final other => other };

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => switch (super.lerpTo(b, t)) { final OutlineInputBorder o => _RuledBorder.of(o), final other => other };

  @override
  void paint(Canvas canvas, Rect rect, {double? gapStart, double gapExtent = 0, double gapPercentage = 0, TextDirection? textDirection}) {
    final rule = Paint()..color = AppArt.paperRule;
    for (var y = rect.top + 13 + 29; y < rect.bottom - 2; y += 30) {
      canvas.drawRect(Rect.fromLTWH(rect.left + 1, y, rect.width - 2, 1), rule);
    }
    super.paint(canvas, rect, gapStart: gapStart, gapExtent: gapExtent, gapPercentage: gapPercentage, textDirection: textDirection);
  }
}
