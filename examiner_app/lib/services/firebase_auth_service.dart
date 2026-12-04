import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants.dart';
import 'auth_service.dart';

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  AppUser? _map(User? u) => u == null
      ? null
      : AppUser(uid: u.uid, email: u.email ?? '', name: u.displayName ?? '');

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AppUser?> authState() => _auth.authStateChanges().map(_map);

  @override
  Future<AppUser> register(
      {required String name,
      required String email,
      required String password}) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      final user = cred.user!;
      await user.updateDisplayName(name.trim());
      // users/{uid}: the document id equals the auth uid.
      await _db.collection(Col.users).doc(user.uid).set({
        F.name: name.trim(),
        F.email: email.trim(),
        F.role: 'candidate',
        F.createdAt: FieldValue.serverTimestamp(),
      });
      return AppUser(uid: user.uid, email: user.email ?? '', name: name.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendly(e.code));
    }
  }

  @override
  Future<AppUser> login(
      {required String email, required String password}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      return _map(cred.user)!;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendly(e.code));
    }
  }

  @override
  Future<void> logout() => _auth.signOut();

  /// Newer SDKs return `invalid-credential` for both wrong password and
  /// unknown user (email-enumeration protection), so it is handled too.
  static String _friendly(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak (at least 6 characters).';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
