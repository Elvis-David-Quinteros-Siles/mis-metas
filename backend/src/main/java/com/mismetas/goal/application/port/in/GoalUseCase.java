package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.CheckIn;
import java.util.Optional;
import java.util.UUID;

/**
 * Repetir un {@code operationId} no repite el cambio: devuelve el estado actual. Los datos no
 * válidos lanzan {@link com.mismetas.goal.domain.InvalidGoalException}.
 */
public interface GoalUseCase {

  GoalResult create(UUID userId, UUID operationId, CreateGoalCommand command);

  GoalResult update(UUID userId, UUID operationId, UpdateGoalCommand command);

  GoalResult delete(UUID userId, UUID operationId, UUID goalId);

  GoalResult restore(UUID userId, UUID operationId, UUID goalId);

  /** Vacío si la meta no existe. El id puede ser distinto del enviado (S-13). */
  Optional<CheckIn> recordCheckIn(UUID userId, UUID operationId, RecordCheckInCommand command);

  /** Suma al total de ese día (RF-20.5). Responde igual que {@link #recordCheckIn}. */
  Optional<CheckIn> addAmount(UUID userId, UUID operationId, AddAmountCommand command);
}
