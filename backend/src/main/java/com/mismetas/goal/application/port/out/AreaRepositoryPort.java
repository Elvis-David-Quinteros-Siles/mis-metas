package com.mismetas.goal.application.port.out;

import com.mismetas.goal.domain.Area;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface AreaRepositoryPort {

  Optional<Area> find(UUID userId, UUID id);

  /** En orden de revisión. */
  List<Area> changedSince(UUID userId, int revision, int limit);

  void save(Area area);
}
