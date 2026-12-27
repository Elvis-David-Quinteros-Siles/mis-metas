package com.mismetas.auth.application.port.out;

import com.mismetas.auth.domain.PasswordReset;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

public interface PasswordResetRepositoryPort {

  /** Bloquea la fila, para que dos intentos a la vez se cuenten los dos. */
  Optional<PasswordReset> lock(UUID userId);

  /** Reemplaza el código anterior de esa cuenta. */
  void save(PasswordReset reset);

  void delete(UUID userId);

  void deleteExpiredBefore(Instant limit);
}
