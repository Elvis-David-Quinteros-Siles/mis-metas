package com.mismetas.shared.application.port.out;

import java.util.UUID;

/** Permite rechazar el token, todavía vigente, de una cuenta borrada. */
public interface AccountExistsPort {

  boolean accountExists(UUID userId);
}
