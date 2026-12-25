package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.in.PurgeGoalsUseCase.ExpiredGoal;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.PurgedGoal;
import com.mismetas.goal.domain.Goal;
import jakarta.persistence.EntityManager;
import java.time.Instant;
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
            .createQuery(
                """
                select (select count(*) from GoalEntity where id = :id)
                    + (select count(*) from PurgedGoalEntity where goalId = :id)
                """,
                Long.class)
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

  @Override
  public List<ExpiredGoal> deletedUntil(Instant limit) {
    return entities
        .createQuery("from GoalEntity where deletedAt <= :limit", GoalEntity.class)
        .setParameter("limit", limit)
        .getResultList()
        .stream()
        .map(GoalEntity::toExpired)
        .toList();
  }

  /** La base borra en cascada los horarios y los registros. */
  @Override
  public void purge(Goal goal, int revision) {
    entities
        .createNativeQuery("delete from goals where id = :id")
        .setParameter("id", goal.id())
        .executeUpdate();
    entities.persist(new PurgedGoalEntity(goal, revision));
  }

  @Override
  public List<PurgedGoal> purgedSince(UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from PurgedGoalEntity where userId = :user and revision > :revision order by revision",
            PurgedGoalEntity.class)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(PurgedGoalEntity::toPurgedGoal)
        .toList();
  }
}
