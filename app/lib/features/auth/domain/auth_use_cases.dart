import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';
import 'package:mismetas/features/auth/domain/local_data.dart';

class AuthUseCases {
  const AuthUseCases(this._repository, this._local);

  static final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  final AuthRepository _repository;
  final LocalData _local;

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

  bool get googleAvailable => _repository.googleAvailable;

  Future<Result<void, AuthFailure>> enterWithGoogle({String? password}) =>
      _repository.enterWithGoogle(password: password);

  Future<bool> enteredWithGoogle() => _repository.enteredWithGoogle();

  /// Falso si el teléfono todavía guarda metas de otra cuenta (S-11).
  Future<bool> claimPhone() async {
    final user = await _repository.userId();
    final owner = await _local.owner();
    if (user == null || user == owner) return true;
    if (owner != null && await _local.hasGoals()) return false;
    await takeOverPhone();
    return true;
  }

  /// Borra lo de la cuenta anterior y deja el teléfono a la actual.
  Future<void> takeOverPhone() async {
    await _local.clear();
    if (await _repository.userId() case final user?) {
      await _local.saveOwner(user);
    }
  }

  /// Sale sin tocar las metas de la otra cuenta.
  Future<void> cancelEntry() => _repository.signOut();

  Future<bool> hasPendingChanges() => _local.hasPendingChanges();

  Future<void> signOut() async {
    await _repository.signOut();
    await _local.clear();
  }

  /// Sin [password], se confirma con Google.
  Future<Result<void, AuthFailure>> deleteAccount(String? password) async {
    final result = await (password == null
        ? _repository.deleteAccountWithGoogle()
        : _repository.deleteAccount(password));
    if (result is Ok) await _local.clear();
    return result;
  }
}
