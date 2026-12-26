package com.mismetas.shared.application.port.out;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

/** Orden de los cambios de cada persona y operaciones ya aplicadas (P-07). */
public interface SyncLogPort {

  enum EntityType {
    GOAL,
    CHECK_IN,
    REMINDERS
  }

  record AppliedOperation(EntityType type, UUID entityId) {}

  /** Hace esperar a otras escrituras de la misma persona hasta que termine la transacción. */
  void lock(UUID userId);

  Optional<AppliedOperation> findApplied(UUID userId, UUID operationId);

  /** Anota la operación y devuelve la revisión nueva. */
  int apply(UUID userId, UUID operationId, AppliedOperation operation, Instant at);

  /** Para los cambios que hace el servidor por su cuenta. */
  int nextRevision(UUID userId);

  void deleteAppliedBefore(Instant limit);
}
