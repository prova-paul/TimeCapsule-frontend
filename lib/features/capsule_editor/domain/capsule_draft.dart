import '../../../core/files/image_picker.dart';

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

class Recipient {
  const Recipient({required this.isSelf, required this.name, required this.email});

  final bool isSelf;
  final String name;
  final String email;
}

/// Myself, or Someone else with a name and email.
class RecipientInput {
  const RecipientInput.self() : isSelf = true, name = null, email = null;
  const RecipientInput.someoneElse(String this.name, String this.email) : isSelf = false;

  final bool isSelf;
  final String? name;
  final String? email;
}

const _keep = Object();

class CapsuleDraft {
  const CapsuleDraft({
    required this.id,
    required this.status,
    this.title,
    this.category,
    this.customLabel,
    this.message,
    this.recipient,
    this.coverUrl,
    this.openingDate,
  });

  final String id;
  final String status;
  final String? title;
  final Category? category;
  final String? customLabel;
  final String? message;
  final Recipient? recipient;

  /// 1-hour pre-signed URL.
  final String? coverUrl;

  /// A calendar date, no time.
  final DateTime? openingDate;

  bool get isSealed => status == 'sealed';

  CapsuleDraft copyWith({Object? recipient = _keep, Object? coverUrl = _keep}) => CapsuleDraft(
        id: id,
        status: status,
        title: title,
        category: category,
        customLabel: customLabel,
        message: message,
        recipient: identical(recipient, _keep) ? this.recipient : recipient as Recipient?,
        coverUrl: identical(coverUrl, _keep) ? this.coverUrl : coverUrl as String?,
        openingDate: openingDate,
      );
}

/// What the editor sends: the client-writable fields only.
class DraftInput {
  const DraftInput({this.title, this.category, this.customLabel, this.message, this.openingDate});

  final String? title;
  final Category? category;
  final String? customLabel;
  final String? message;
  final DateTime? openingDate;
}

/// Failures are thrown as `AppError`.
abstract interface class CapsuleEditorRepository {
  Future<CapsuleDraft> fetch(String id);
  Future<CapsuleDraft> create(DraftInput input);
  Future<CapsuleDraft> update(String id, DraftInput input);

  /// Drafts only.
  Future<void> delete(String id);

  Future<CapsuleDraft> setRecipient(String id, RecipientInput input);
  Future<CapsuleDraft> clearRecipient(String id);

  /// Seals a complete Draft for good; MISSING_FIELDS, INVALID_OPENING_DATE or NOT_DRAFT otherwise.
  Future<void> seal(String id);

  /// Adds or replaces the cover; [onProgress] gets 0–1.
  Future<CapsuleDraft> uploadCover(String id, PickedImage image, {void Function(double)? onProgress});
}
