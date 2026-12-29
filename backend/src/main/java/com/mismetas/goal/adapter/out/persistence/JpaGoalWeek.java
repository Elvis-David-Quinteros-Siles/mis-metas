package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.out.GoalWeekPort;
import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import jakarta.persistence.EntityManager;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.stereotype.Repository;

@Repository
class JpaGoalWeek implements GoalWeekPort {

  private final EntityManager entities;

  JpaGoalWeek(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public List<Goal> activeGoals(UUID userId) {
    return entities
        .createQuery(
            """
            select distinct g from GoalEntity g left join fetch g.schedules
            where g.userId = :user and g.deletedAt is null order by g.createdOn, g.id
            """,
            GoalEntity.class)
        .setParameter("user", userId)
        .getResultList()
        .stream()
        .map(GoalEntity::toDomain)
        .toList();
  }

  @Override
  public List<CheckIn> checkIns(UUID userId, LocalDate from, LocalDate to) {
    return entities
        .createQuery(
            "from CheckInEntity where userId = :user and localDate between :from and :to",
            CheckInEntity.class)
        .setParameter("user", userId)
        .setParameter("from", from)
        .setParameter("to", to)
        .getResultList()
        .stream()
        .map(CheckInEntity::toDomain)
        .toList();
  }

  @Override
  public Set<LocalDate> restDays(UUID userId, LocalDate from, LocalDate to) {
    return entities
        .createQuery(
            """
            select localDate from RestDayEntity
            where userId = :user and resting = true and localDate between :from and :to
            """,
            LocalDate.class)
        .setParameter("user", userId)
        .setParameter("from", from)
        .setParameter("to", to)
        .getResultList()
        .stream()
        .collect(Collectors.toUnmodifiableSet());
  }
}
