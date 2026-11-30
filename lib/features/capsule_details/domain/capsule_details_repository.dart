/// What a member may see of a Capsule; content only after the Unlock Moment (decided by the server).
class CapsuleDetails {
  const CapsuleDetails({
    required this.id,
    this.title,
    this.category,
    this.customLabel,
    this.openingDate,
    this.unlockAt,
    this.coverUrl,
    this.recipientName,
    this.recipientEmail,
    required this.isOwner,
    required this.sealed,
    required this.unlocked,
    this.message,
    this.ownerName,
    this.recipientIsSelf = false,
  });

  final String id;
  final String? title;
  final String? category;
  final String? customLabel;
  final DateTime? openingDate;
  final DateTime? unlockAt;
  final String? coverUrl;
  final String? recipientName;

  /// Owner only (G-7).
  final String? recipientEmail;
  final bool isOwner;
  final bool sealed;
  final bool unlocked;

  /// Present only once the server says the content is readable.
  final String? message;

  /// For the Invite Message.
  final String? ownerName;
  final bool recipientIsSelf;
}

abstract interface class CapsuleDetailsRepository {
  Future<CapsuleDetails> fetch(String id);

  /// First view after unlock (spec: First opened is recorded); the server keeps the first time.
  Future<void> markOpened(String id);

  /// Owner only; always sends the second-confirmation flag the server requires.
  Future<void> deletePermanently(String id);
}
