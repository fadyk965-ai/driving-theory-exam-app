import 'dart:async';
import 'auth_service.dart';

class FakeAuthService implements AuthService {
  final _ctrl = StreamController<AppUser?>.broadcast();
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authState() async* {
    yield _user;
    yield* _ctrl.stream;
  }

  Future<AppUser> _signIn(String email, String name) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _user = AppUser(uid: 'fake-uid', email: email, name: name);
    _ctrl.add(_user);
    return _user!;
  }

  @override
  Future<AppUser> register(
      {required String name,
      required String email,
      required String password}) async {
    if (email == 'used@test.com') {
      await Future.delayed(const Duration(milliseconds: 600));
      throw const AuthFailure('This email is already registered.');
    }
    return _signIn(email, name);
  }

  @override
  Future<AppUser> login(
      {required String email, required String password}) async {
    if (password == 'wrong') {
      await Future.delayed(const Duration(milliseconds: 600));
      throw const AuthFailure('Wrong email or password.');
    }
    return _signIn(email, 'Fake Candidate');
  }

  @override
  Future<void> logout() async {
    _user = null;
    _ctrl.add(null);
  }
}
