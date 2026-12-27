package com.mismetas.progress.adapter.out.persistence;

import com.mismetas.goal.application.port.out.PurgedDaysPort;
import com.mismetas.progress.application.port.out.GardenRepositoryPort;
import com.mismetas.progress.domain.Garden;
import jakarta.persistence.EntityManager;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaGardenRepository implements GardenRepositoryPort, PurgedDaysPort {

  private final EntityManager entities;

  JpaGardenRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<Garden> find(UUID userId) {
    List<?> found =
        entities
            .createNativeQuery(
                "select purged_days, revision from account_gardens where user_id = :user")
            .setParameter("user", userId)
            .getResultList();
    return found.stream()
        .findFirst()
        .map(Object[].class::cast)
        .map(row -> new Garden(((Number) row[0]).intValue(), ((Number) row[1]).intValue()));
  }

  @Override
  public void add(UUID userId, int fulfilledDays, int revision) {
    entities
        .createNativeQuery(
            """
            insert into account_gardens (user_id, purged_days, revision)
            values (:user, :days, :revision)
            on conflict (user_id) do update
            set purged_days = account_gardens.purged_days + excluded.purged_days,
                revision = excluded.revision
            """)
        .setParameter("user", userId)
        .setParameter("days", fulfilledDays)
        .setParameter("revision", revision)
        .executeUpdate();
  }
}
