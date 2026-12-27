package com.mismetas.goal.application.port.out;

import com.mismetas.goal.domain.RestDay;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface RestDayRepositoryPort {

  Optional<RestDay> find(UUID userId, LocalDate date);

  /** En orden de revisión. */
  List<RestDay> changedSince(UUID userId, int revision, int limit);

  void save(RestDay restDay);
}
