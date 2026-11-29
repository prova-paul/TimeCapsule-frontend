class Profile {
  const Profile({required this.fullName, required this.email, required this.homeTimeZone, required this.remindersEnabled});

  final String fullName;
  final String email;
  final String homeTimeZone;
  final bool remindersEnabled;
}

abstract interface class ProfileRepository {
  Future<Profile> fetch();
}
