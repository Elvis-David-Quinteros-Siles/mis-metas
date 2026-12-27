package com.mismetas.auth.application.port.out;

import com.mismetas.auth.domain.RefreshSession;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/** Las lecturas bloquean la fila, para que dos renovaciones a la vez no se crucen. */
public interface RefreshSessionRepositoryPort {

  Optional<RefreshSession> lockByTokenHash(String tokenHash);

  Optional<RefreshSession> lockById(UUID id);

  void insert(RefreshSession session);

  void update(RefreshSession session);

  void revokeFamily(UUID familyId, Instant at);

  /** Cierra la sesión en todos los teléfonos. */
  void revokeAll(UUID userId, Instant at);

  void deleteExpiredBefore(Instant limit);
}
