package com.mismetas.shared.application.port.out;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

/** Orden de los cambios de cada persona y operaciones ya aplicadas (P-07). */
public interface SyncLogPort {

  enum EntityType {
    GOAL,
    CHECK_IN,
    REMINDERS,
    REST_DAY,
    REWARD,
    CHALLENGE,
    AREA,
    PROJECT,
    PROJECT_STEP,
    TASK,
    SPECIAL_DATE,
    DAY_FOCUS,
    DAY_NOTE,
    MONTH_REVIEW,
    LETTER,
    WIN
  }

  /**
   * Un descanso, lo elegido para un día, una nota y una revisión se reconocen por {@code
   * entityDate}; lo demás, por {@code entityId}.
   */
  record AppliedOperation(EntityType type, UUID entityId, LocalDate entityDate) {

    public AppliedOperation(EntityType type, UUID entityId) {
      this(type, entityId, null);
    }

    public static AppliedOperation ofRestDay(LocalDate date) {
      return new AppliedOperation(EntityType.REST_DAY, null, date);
    }
  }

  /** Hace esperar a otras escrituras de la misma persona hasta que termine la transacción. */
  void lock(UUID userId);

  /** La del último cambio de la persona. */
  int currentRevision(UUID userId);

  Optional<AppliedOperation> findApplied(UUID userId, UUID operationId);

  /** Anota la operación y devuelve la revisión nueva. */
  int apply(UUID userId, UUID operationId, AppliedOperation operation, Instant at);

  /** Para los cambios que hace el servidor por su cuenta. */
  int nextRevision(UUID userId);

  void deleteAppliedBefore(Instant limit);
}
