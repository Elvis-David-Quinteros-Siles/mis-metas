import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';
import 'package:mismetas/features/auth/domain/local_data.dart';

class AuthUseCases {
  const AuthUseCases(this._repository, this._local);

  static final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  static final _code = RegExp(r'^[0-9]{6}$');

  final AuthRepository _repository;
  final LocalData _local;

  Stream<void> get sessionRejected => _repository.sessionRejected;

  Future<bool> hasSession() => _repository.hasSession();

  Future<Result<void, AuthFailure>> signUp(
    String email,
    String password,
  ) async {
    final cleanEmail = email.trim();
    if (!_isEmail(cleanEmail)) return const Err(AuthFailure.invalidEmail);
    if (!_isPassword(password)) return const Err(AuthFailure.invalidPassword);
    return _repository.signUp(cleanEmail, password);
  }

  Future<Result<void, AuthFailure>> signIn(String email, String password) =>
      _repository.signIn(email.trim(), password);

  Future<Result<void, AuthFailure>> sendCode(String email) async {
    final cleanEmail = email.trim();
    if (!_isEmail(cleanEmail)) return const Err(AuthFailure.invalidEmail);
    return _repository.sendCode(cleanEmail);
  }

  Future<Result<void, AuthFailure>> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    if (!_code.hasMatch(code)) return const Err(AuthFailure.codeInvalid);
    if (!_isPassword(newPassword)) {
      return const Err(AuthFailure.invalidPassword);
    }
    return _repository.resetPassword(email.trim(), code, newPassword);
  }

  static bool _isEmail(String value) =>
      value.length <= 254 && _email.hasMatch(value);

  static bool _isPassword(String value) =>
      value.length >= 10 && value.length <= 128;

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
