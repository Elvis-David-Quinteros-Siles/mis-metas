package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.out.PurgedGoal;
import com.mismetas.goal.domain.Goal;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.util.UUID;

@Entity
@Table(name = "purged_goals")
@IdClass(PurgedGoalEntity.Key.class)
class PurgedGoalEntity {

  record Key(UUID goalId, UUID userId) {}

  @Id
  @Column(name = "goal_id")
  private UUID goalId;

  @Id
  @Column(name = "user_id")
  private UUID userId;

  private int revision;

  protected PurgedGoalEntity() {}

  PurgedGoalEntity(Goal goal, int revision) {
    this.goalId = goal.id();
    this.userId = goal.userId();
    this.revision = revision;
  }

  PurgedGoal toPurgedGoal() {
    return new PurgedGoal(goalId, revision);
  }
}
