package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.CheckInStatus;
import jakarta.persistence.EntityManager;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaCheckInRepository implements CheckInRepositoryPort {

  private final EntityManager entities;

  JpaCheckInRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<CheckIn> find(UUID userId, UUID goalId, LocalDate date) {
    return entities
        .createQuery(
            "from CheckInEntity where userId = :user and goalId = :goal and localDate = :date",
            CheckInEntity.class)
        .setParameter("user", userId)
        .setParameter("goal", goalId)
        .setParameter("date", date)
        .getResultList()
        .stream()
        .findFirst()
        .map(CheckInEntity::toDomain);
  }

  @Override
  public boolean idExists(UUID id) {
    return entities
            .createQuery("select count(*) from CheckInEntity where id = :id", Long.class)
            .setParameter("id", id)
            .getSingleResult()
        > 0;
  }

  @Override
  public List<CheckIn> changedSince(UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from CheckInEntity where userId = :user and revision > :revision order by revision",
            CheckInEntity.class)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(CheckInEntity::toDomain)
        .toList();
  }

  @Override
  public int countFulfilled(UUID goalId) {
    return entities
        .createQuery(
            "select count(*) from CheckInEntity where goalId = :goal and status <> :none",
            Long.class)
        .setParameter("goal", goalId)
        .setParameter("none", CheckInStatus.NONE)
        .getSingleResult()
        .intValue();
  }

  @Override
  public void save(CheckIn checkIn) {
    entities.merge(new CheckInEntity(checkIn));
  }
}
