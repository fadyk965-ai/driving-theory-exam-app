/// Neutral user type so the UI never touches firebase_auth classes.
class AppUser {
  final String uid;
  final String email;
  final String name;
  const AppUser({required this.uid, required this.email, required this.name});
}

/// Thrown with a message that is safe to show directly to the user (F2).
class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => message;
}

abstract class AuthService {
  Stream<AppUser?> authState();
  AppUser? get currentUser;
  Future<AppUser> register(
      {required String name, required String email, required String password});
  Future<AppUser> login({required String email, required String password});
  Future<void> logout();
}
