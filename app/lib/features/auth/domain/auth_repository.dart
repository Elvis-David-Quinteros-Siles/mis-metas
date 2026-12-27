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

  /// Pide un código por correo. No dice si la cuenta existe (RF-24.1).
  Future<Result<void, AuthFailure>> sendCode(String email);

  /// Cambia la contraseña y entra.
  Future<Result<void, AuthFailure>> resetPassword(
    String email,
    String code,
    String newPassword,
  );

  /// Falso si esta versión se compiló sin Google (S-40).
  bool get googleAvailable;

  /// Con [password] une la cuenta que ya tiene ese correo, sin abrir Google
  /// otra vez.
  Future<Result<void, AuthFailure>> enterWithGoogle({String? password});

  /// La última forma de entrar en este teléfono (S-41).
  Future<bool> enteredWithGoogle();

  /// Funciona sin internet: la revocación se envía al reconectar (RF-01.5).
  Future<void> signOut();

  Future<Result<void, AuthFailure>> deleteAccount(String password);

  Future<Result<void, AuthFailure>> deleteAccountWithGoogle();
}
