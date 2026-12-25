package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.CheckIn;
import java.util.Optional;
import java.util.UUID;

/** Los datos no válidos lanzan {@link com.mismetas.goal.domain.InvalidGoalException}. */
public interface GoalUseCase {

  GoalResult create(UUID userId, CreateGoalCommand command);

  GoalResult update(UUID userId, UpdateGoalCommand command);

  GoalResult delete(UUID userId, UUID goalId);

  GoalResult restore(UUID userId, UUID goalId);

  /** Vacío si la meta no existe. El id puede ser distinto del enviado (S-13). */
  Optional<CheckIn> recordCheckIn(UUID userId, RecordCheckInCommand command);
}
