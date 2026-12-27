package com.mismetas.progress.adapter.out.persistence;

import com.mismetas.progress.domain.Challenge;
import com.mismetas.progress.domain.ChallengeEnd;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "challenges")
class ChallengeEntity {

  @Id private UUID id;

  @Column(name = "goal_id")
  private UUID goalId;

  @Column(name = "user_id")
  private UUID userId;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  private int days;

  @Column(name = "started_on")
  private LocalDate startedOn;

  @Column(name = "ended_on")
  private LocalDate endedOn;

  @Enumerated(EnumType.STRING)
  @JdbcTypeCode(SqlTypes.VARCHAR)
  private ChallengeEnd ending;

  private int revision;

  protected ChallengeEntity() {}

  ChallengeEntity(Challenge challenge) {
    id = challenge.id();
    goalId = challenge.goalId();
    userId = challenge.userId();
    days = challenge.days();
    startedOn = challenge.startedOn();
    endedOn = challenge.endedOn();
    ending = challenge.end();
    revision = challenge.revision();
  }

  Challenge toDomain() {
    return new Challenge(id, goalId, userId, days, startedOn, endedOn, ending, revision);
  }
}
