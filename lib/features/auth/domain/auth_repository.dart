/// Account actions. Failures are thrown as `AppError`.
abstract interface class AuthRepository {
  Future<void> signUp({required String fullName, required String email, required String password, required String timeZone});

  Future<void> verify(String token);

  /// Sends a 1-hour reset link if the account exists; never says whether it does.
  Future<void> forgotPassword(String email);

  Future<void> resetPassword(String token, String password);

  /// Returns the access token; the refresh cookie is set by the API.
  Future<String> login(String email, String password);
}
