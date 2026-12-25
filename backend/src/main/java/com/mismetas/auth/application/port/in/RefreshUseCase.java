package com.mismetas.auth.application.port.in;

import java.util.Optional;

public interface RefreshUseCase {

  /** Vacío si hay que volver a iniciar sesión. */
  Optional<AuthTokens> refresh(String refreshToken);
}
