package com.mismetas.progress.adapter.out.persistence;

import com.mismetas.progress.domain.Reward;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "rewards")
class RewardEntity {

  @Id private UUID id;

  @Column(name = "goal_id")
  private UUID goalId;

  @Column(name = "user_id")
  private UUID userId;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  private Integer milestone;

  @Column(name = "challenge_id")
  private UUID challengeId;

  private String text;

  @Column(name = "enjoyed_on")
  private LocalDate enjoyedOn;

  private boolean removed;
  private int revision;

  protected RewardEntity() {}

  RewardEntity(Reward reward) {
    id = reward.id();
    goalId = reward.goalId();
    userId = reward.userId();
    milestone = reward.milestone();
    challengeId = reward.challengeId();
    text = reward.text();
    enjoyedOn = reward.enjoyedOn();
    removed = reward.removed();
    revision = reward.revision();
  }

  Reward toDomain() {
    return new Reward(
        id, goalId, userId, milestone, challengeId, text, enjoyedOn, removed, revision);
  }
}
