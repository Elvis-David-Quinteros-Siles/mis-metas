package com.mismetas.goal.application.port.out;

import com.mismetas.goal.domain.Goal;
import java.util.Optional;
import java.util.UUID;

public interface GoalRepositoryPort {

  Optional<Goal> find(UUID userId, UUID id);

  /** También es verdadero si la meta es de otra persona. */
  boolean idExists(UUID id);

  void save(Goal goal);
}
