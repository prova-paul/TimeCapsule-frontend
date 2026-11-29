import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/files/image_picker.dart';
import '../domain/capsule_draft.dart';
import '../providers.dart';

/// The Draft being edited; null until a new one is first saved.
class DraftController extends AsyncNotifier<CapsuleDraft?> {
  DraftController(this.id);

  final String? id;

  @override
  Future<CapsuleDraft?> build() async => id == null ? null : ref.read(capsuleEditorRepositoryProvider).fetch(id!);

  /// Returns the error, or null when saved. Never clears the form, so unsaved text survives failures.
  Future<Object?> save(DraftInput input) async {
    final repo = ref.read(capsuleEditorRepositoryProvider);
    try {
      final current = state.value;
      state = AsyncData(current == null ? await repo.create(input) : await repo.update(current.id, input));
      return null;
    } catch (e) {
      return e;
    }
  }

  /// null = no Recipient yet.
  Future<Object?> saveRecipient(RecipientInput? input) async {
    final repo = ref.read(capsuleEditorRepositoryProvider);
    final draft = state.value!;
    try {
      if (input != null) {
        state = AsyncData(await repo.setRecipient(draft.id, input));
      } else if (draft.recipient != null) {
        state = AsyncData(await repo.clearRecipient(draft.id));
      }
      return null;
    } catch (e) {
      return e;
    }
  }

  Future<Object?> seal() async {
    final repo = ref.read(capsuleEditorRepositoryProvider);
    try {
      await repo.seal(state.value!.id);
      state = AsyncData(await repo.fetch(state.value!.id));
      return null;
    } catch (e) {
      return e;
    }
  }

  /// Throws `AppError`; the caller lists the reason next to that file.
  Future<PhotoItem> addPhoto(PickedImage image, void Function(double) onProgress) =>
      ref.read(capsuleEditorRepositoryProvider).addPhoto(state.value!.id, image, onProgress: onProgress);

  Future<Object?> updatePhoto(String photoId, String caption, String description) async {
    String? orNull(String s) => s.trim().isEmpty ? null : s.trim();
    try {
      await ref.read(capsuleEditorRepositoryProvider).updatePhoto(state.value!.id, photoId, caption: orNull(caption), description: orNull(description));
      return null;
    } catch (e) {
      return e;
    }
  }

  Future<Object?> uploadCover(PickedImage image, void Function(double) onProgress) async {
    try {
      state = AsyncData(await ref.read(capsuleEditorRepositoryProvider).uploadCover(state.value!.id, image, onProgress: onProgress));
      return null;
    } catch (e) {
      return e;
    }
  }

  Future<Object?> delete() async {
    try {
      await ref.read(capsuleEditorRepositoryProvider).delete(state.value!.id);
      return null;
    } catch (e) {
      return e;
    }
  }
}

final draftControllerProvider = AsyncNotifierProvider.autoDispose.family<DraftController, CapsuleDraft?, String?>(DraftController.new);
