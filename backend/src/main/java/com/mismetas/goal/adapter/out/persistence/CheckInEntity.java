package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.CheckInStatus;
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
@Table(name = "check_ins")
class CheckInEntity {

  @Id private UUID id;

  @Column(name = "goal_id")
  private UUID goalId;

  @Column(name = "user_id")
  private UUID userId;

  @Column(name = "local_date")
  private LocalDate localDate;

  @Enumerated(EnumType.STRING)
  @JdbcTypeCode(SqlTypes.VARCHAR)
  private CheckInStatus status;

  private boolean skipped;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  private int amount;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  private Integer target;

  private int revision;

  protected CheckInEntity() {}

  CheckInEntity(CheckIn checkIn) {
    id = checkIn.id();
    goalId = checkIn.goalId();
    userId = checkIn.userId();
    localDate = checkIn.localDate();
    status = checkIn.status();
    skipped = checkIn.skipped();
    amount = checkIn.amount();
    target = checkIn.target();
    revision = checkIn.revision();
  }

  CheckIn toDomain() {
    return new CheckIn(id, goalId, userId, localDate, status, skipped, amount, target, revision);
  }
}
