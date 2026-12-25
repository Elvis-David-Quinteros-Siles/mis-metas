package com.mismetas.goal.application.port.in;

import java.util.List;
import java.util.UUID;

/** Elimina las metas que ya pasaron 30 días en «Borradas» (RF-08.3). */
public interface PurgeGoalsUseCase {

  record ExpiredGoal(UUID userId, UUID goalId) {}

  List<ExpiredGoal> findExpired();

  /** Cada meta va en su transacción. No hace nada si la persona la recuperó mientras tanto. */
  void purge(ExpiredGoal expired);
}
