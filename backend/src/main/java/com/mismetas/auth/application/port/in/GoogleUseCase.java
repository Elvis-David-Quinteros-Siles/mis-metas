package com.mismetas.auth.application.port.in;

import java.util.Optional;
import java.util.UUID;

public interface GoogleUseCase {

  /**
   * Entra con Google y crea la cuenta si es la primera vez. Con {@code password} une la cuenta que
   * ya tiene ese correo. Vacío si esa contraseña no es correcta.
   *
   * @throws GoogleRejectedException si el token no es de Google para esta app
   * @throws LinkRequiredException si el correo ya tiene cuenta y falta la contraseña
   */
  Optional<AuthTokens> enter(String idToken, String timeZone, String password);

  /** Borra la cuenta y todos sus datos. Falso si el token no es de la cuenta de Google unida. */
  boolean deleteAccount(UUID userId, String idToken);
}
