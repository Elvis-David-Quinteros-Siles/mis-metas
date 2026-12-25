import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';

class AuthUseCases {
  const AuthUseCases(this._repository);

  static final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  final AuthRepository _repository;

  Stream<void> get sessionRejected => _repository.sessionRejected;

  Future<bool> hasSession() => _repository.hasSession();

  Future<Result<void, AuthFailure>> signUp(
    String email,
    String password,
  ) async {
    final cleanEmail = email.trim();
    if (cleanEmail.length > 254 || !_email.hasMatch(cleanEmail)) {
      return const Err(AuthFailure.invalidEmail);
    }
    if (password.length < 10 || password.length > 128) {
      return const Err(AuthFailure.invalidPassword);
    }
    return _repository.signUp(cleanEmail, password);
  }

  Future<Result<void, AuthFailure>> signIn(String email, String password) =>
      _repository.signIn(email.trim(), password);

  Future<void> signOut() => _repository.signOut();

  Future<Result<void, AuthFailure>> deleteAccount(String password) =>
      _repository.deleteAccount(password);
}
