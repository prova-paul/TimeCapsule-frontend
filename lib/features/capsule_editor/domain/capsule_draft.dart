enum Category {
  personal('Personal'),
  celebration('Celebration'),
  relationship('Relationship'),
  other('Other');

  const Category(this.label);
  final String label;
}

/// Text limits (D-06), shared by fields and counters.
abstract final class Limits {
  static const title = 80;
  static const customLabel = 30;
  static const message = 10000;
}

class CapsuleDraft {
  const CapsuleDraft({required this.id, required this.status, this.title, this.category, this.customLabel, this.message});

  final String id;
  final String status;
  final String? title;
  final Category? category;
  final String? customLabel;
  final String? message;
}

/// What the editor sends: the client-writable fields only.
class DraftInput {
  const DraftInput({this.title, this.category, this.customLabel, this.message});

  final String? title;
  final Category? category;
  final String? customLabel;
  final String? message;
}

/// Failures are thrown as `AppError`.
abstract interface class CapsuleEditorRepository {
  Future<CapsuleDraft> fetch(String id);
  Future<CapsuleDraft> create(DraftInput input);
  Future<CapsuleDraft> update(String id, DraftInput input);

  /// Drafts only.
  Future<void> delete(String id);
}
