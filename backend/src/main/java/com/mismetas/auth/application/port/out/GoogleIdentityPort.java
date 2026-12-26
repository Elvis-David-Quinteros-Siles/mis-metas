package com.mismetas.auth.application.port.out;

import com.mismetas.auth.domain.GoogleIdentity;
import java.util.Optional;

public interface GoogleIdentityPort {

  /** Comprueba el token (S-39). Vacío si no es válido. */
  Optional<GoogleIdentity> verify(String idToken);
}
