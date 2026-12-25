package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.domain.Goal;
import jakarta.persistence.EntityManager;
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
  public void save(Goal goal) {
    entities.merge(new GoalEntity(goal));
  }
}
