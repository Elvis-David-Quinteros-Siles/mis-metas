package com.mismetas.sync.application.port.out;

import java.util.Set;
import java.util.UUID;

/** Dice qué leer, para no consultar tablas sin novedades (RNF-02). */
public interface ChangedKindsPort {

  enum Kind {
    GOAL,
    CHECK_IN,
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
    WIN,
    GARDEN,
    REMINDERS,
    PURGED_GOAL
  }

  /** Lo que tiene algún cambio con revisión mayor que {@code revision}. */
  Set<Kind> changedSince(UUID userId, int revision);
}
