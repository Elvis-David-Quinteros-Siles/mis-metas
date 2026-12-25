package com.mismetas.auth.application.port.in;

import java.util.Optional;

public interface LoginUseCase {

  /** Vacío si el correo o la contraseña no son correctos, sin decir cuál. */
  Optional<AuthTokens> login(String email, String password);
}
