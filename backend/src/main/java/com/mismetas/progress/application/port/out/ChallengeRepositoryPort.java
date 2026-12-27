package com.mismetas.progress.application.port.out;

import com.mismetas.progress.domain.Challenge;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ChallengeRepositoryPort {

  Optional<Challenge> find(UUID userId, UUID id);

  Optional<Challenge> findActive(UUID userId, UUID goalId);

  /** También es verdadero si el reto es de otra persona. */
  boolean idExists(UUID id);

  /** En orden de revisión. */
  List<Challenge> changedSince(UUID userId, int revision, int limit);

  void save(Challenge challenge);
}
