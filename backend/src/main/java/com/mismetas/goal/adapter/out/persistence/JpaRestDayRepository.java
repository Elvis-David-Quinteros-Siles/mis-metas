package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.out.RestDayRepositoryPort;
import com.mismetas.goal.domain.RestDay;
import jakarta.persistence.EntityManager;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaRestDayRepository implements RestDayRepositoryPort {

  private final EntityManager entities;

  JpaRestDayRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<RestDay> find(UUID userId, LocalDate date) {
    return Optional.ofNullable(
            entities.find(RestDayEntity.class, new RestDayEntity.Key(userId, date)))
        .map(RestDayEntity::toDomain);
  }

  @Override
  public List<RestDay> changedSince(UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from RestDayEntity where userId = :user and revision > :revision order by revision",
            RestDayEntity.class)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(RestDayEntity::toDomain)
        .toList();
  }

  @Override
  public void save(RestDay restDay) {
    entities.merge(new RestDayEntity(restDay));
  }
}
