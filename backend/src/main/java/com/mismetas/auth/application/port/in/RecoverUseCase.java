package com.mismetas.auth.application.port.in;

import java.util.Optional;

public interface RecoverUseCase {

  /**
   * Comprueba lo que se puede decir sin revelar si la cuenta existe.
   *
   * @throws MailUnavailableException si no hay servicio de correo
   */
  void check(String email);

  /** Envía un código si la cuenta existe. Tarda distinto si no existe: no hacer esperar por él. */
  void sendCode(String email);

  /** Vacío si el código no sirve, por cualquier motivo (RF-24.4). */
  Optional<AuthTokens> resetPassword(String email, String code, String newPassword);
}
