class Profile {
  const Profile({required this.fullName, required this.email, required this.homeTimeZone, required this.remindersEnabled});

  final String fullName;
  final String email;
  final String homeTimeZone;
  final bool remindersEnabled;
}

/// Failures are thrown as `AppError`.
abstract interface class ProfileRepository {
  Future<Profile> fetch();

  /// Email is not editable in the MVP.
  Future<Profile> update({String? fullName, bool? remindersEnabled, String? homeTimeZone});

  /// Ends every other session; returns this device's new access token.
  Future<String> changePassword(String currentPassword, String newPassword);

  Future<List<String>> timeZones();
}
