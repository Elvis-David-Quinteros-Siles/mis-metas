package com.mismetas.reminder.adapter.out.persistence;

import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.reminder.domain.ReminderSettings;
import jakarta.persistence.EntityManager;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaReminderRepository implements ReminderRepositoryPort {

  private final EntityManager entities;

  JpaReminderRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<ReminderSettings> find(UUID userId) {
    return Optional.ofNullable(entities.find(ReminderEntity.class, userId))
        .map(ReminderEntity::toDomain);
  }

  @Override
  public void save(ReminderSettings settings) {
    entities.merge(new ReminderEntity(settings));
  }
}
