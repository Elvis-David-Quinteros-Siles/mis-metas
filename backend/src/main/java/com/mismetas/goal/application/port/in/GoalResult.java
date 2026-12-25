package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.Goal;

public sealed interface GoalResult {

  record Saved(Goal goal) implements GoalResult {}

  /** No se guardó nada. Lleva la meta tal como está en el servidor. */
  record Conflict(Goal goal) implements GoalResult {}

  /** No existe, es de otra persona o ya pasó 30 días borrada: no se distingue. */
  record NotFound() implements GoalResult {}
}
