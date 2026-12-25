package com.mismetas.goal.application.port.out;

import com.mismetas.goal.application.port.in.PurgeGoalsUseCase.ExpiredGoal;
import com.mismetas.goal.domain.Goal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface GoalRepositoryPort {

  Optional<Goal> find(UUID userId, UUID id);

  /** También es verdadero si la meta es de otra persona o ya se eliminó. */
  boolean idExists(UUID id);

  /** En orden de revisión. */
  List<Goal> changedSince(UUID userId, int revision, int limit);

  void save(Goal goal);

  List<ExpiredGoal> deletedUntil(Instant limit);

  /** Elimina la meta con sus registros y deja solo su id. */
  void purge(Goal goal, int revision);

  /** En orden de revisión. */
  List<PurgedGoal> purgedSince(UUID userId, int revision, int limit);
}
