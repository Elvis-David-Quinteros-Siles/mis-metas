package com.mismetas.progress.application.port.out;

import com.mismetas.progress.domain.Reward;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface RewardRepositoryPort {

  Optional<Reward> find(UUID userId, UUID id);

  /** El premio que ya tiene el mismo logro o el mismo reto. */
  Optional<Reward> findSame(Reward reward);

  /** También es verdadero si el premio es de otra persona. */
  boolean idExists(UUID id);

  /** En orden de revisión. */
  List<Reward> changedSince(UUID userId, int revision, int limit);

  void save(Reward reward);
}
