/// Account actions. Failures are thrown as `AppError`.
abstract interface class AuthRepository {
  Future<void> signUp({required String fullName, required String email, required String password, required String timeZone});

  Future<void> verify(String token);

  /// Returns the access token; the refresh cookie is set by the API.
  Future<String> login(String email, String password);
}
