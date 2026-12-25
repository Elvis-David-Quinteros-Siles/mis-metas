package com.mismetas.auth.application.port.in;

public interface LogoutUseCase {

  /** Revoca la sesión del token. Repetirlo o enviar un token desconocido no es un error. */
  void logout(String refreshToken);
}
