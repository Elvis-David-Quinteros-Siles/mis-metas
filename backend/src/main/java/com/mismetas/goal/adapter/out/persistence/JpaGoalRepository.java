package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.domain.Goal;
import jakarta.persistence.EntityManager;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaGoalRepository implements GoalRepositoryPort {

  private final EntityManager entities;

  JpaGoalRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<Goal> find(UUID userId, UUID id) {
    return entities
        .createQuery(
            "from GoalEntity g left join fetch g.schedules where g.id = :id and g.userId = :user",
            GoalEntity.class)
        .setParameter("id", id)
        .setParameter("user", userId)
        .getResultList()
        .stream()
        .findFirst()
        .map(GoalEntity::toDomain);
  }

  @Override
  public boolean idExists(UUID id) {
    return entities
            .createQuery("select count(*) from GoalEntity where id = :id", Long.class)
            .setParameter("id", id)
            .getSingleResult()
        > 0;
  }

  @Override
  public List<Goal> changedSince(UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from GoalEntity where userId = :user and revision > :revision order by revision",
            GoalEntity.class)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(GoalEntity::toDomain)
        .toList();
  }

  @Override
  public void save(Goal goal) {
    entities.merge(new GoalEntity(goal));
  }
}
