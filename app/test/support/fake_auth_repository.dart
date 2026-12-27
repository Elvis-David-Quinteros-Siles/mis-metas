import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  bool session = false;
  AuthFailure? nextFailure;
  int signOuts = 0;
  bool google = false;
  String? linkedWith;
  final codesFor = <String>[];
  (String, String, String)? resetWith;
  final rejected = StreamController<void>.broadcast();

  @override
  Stream<void> get sessionRejected => rejected.stream;

  @override
  Future<bool> hasSession() async => session;

  @override
  Future<String?> userId() async => session ? 'ana' : null;

  Future<Result<void, AuthFailure>> _answer({
    required bool sessionAfter,
  }) async {
    if (nextFailure case final failure?) return Err(failure);
    session = sessionAfter;
    return const Ok(null);
  }

  @override
  Future<Result<void, AuthFailure>> signIn(String email, String password) =>
      _answer(sessionAfter: true);

  @override
  Future<Result<void, AuthFailure>> signUp(String email, String password) =>
      _answer(sessionAfter: true);

  @override
  Future<Result<void, AuthFailure>> sendCode(String email) async {
    if (nextFailure case final failure?) return Err(failure);
    codesFor.add(email);
    return const Ok(null);
  }

  @override
  Future<Result<void, AuthFailure>> resetPassword(
    String email,
    String code,
    String newPassword,
  ) {
    resetWith = (email, code, newPassword);
    return _answer(sessionAfter: true);
  }

  @override
  bool googleAvailable = true;

  @override
  Future<bool> enteredWithGoogle() async => google;

  @override
  Future<Result<void, AuthFailure>> enterWithGoogle({String? password}) async {
    linkedWith = password;
    final result = await _answer(sessionAfter: true);
    google = result is Ok;
    return result;
  }

  @override
  Future<Result<void, AuthFailure>> deleteAccountWithGoogle() =>
      _answer(sessionAfter: false);

  @override
  Future<Result<void, AuthFailure>> deleteAccount(String password) =>
      _answer(sessionAfter: false);

  @override
  Future<void> signOut() async {
    signOuts++;
    google = false;
    session = false;
  }
}
