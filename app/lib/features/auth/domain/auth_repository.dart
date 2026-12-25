import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';

abstract interface class AuthRepository {
  /// Avisa cuando el servidor rechaza la renovación (RF-01.4).
  Stream<void> get sessionRejected;

  Future<bool> hasSession();

  /// La cuenta de la sesión guardada.
  Future<String?> userId();

  Future<Result<void, AuthFailure>> signUp(String email, String password);

  Future<Result<void, AuthFailure>> signIn(String email, String password);

  /// Funciona sin internet: la revocación se envía al reconectar (RF-01.5).
  Future<void> signOut();

  Future<Result<void, AuthFailure>> deleteAccount(String password);
}
