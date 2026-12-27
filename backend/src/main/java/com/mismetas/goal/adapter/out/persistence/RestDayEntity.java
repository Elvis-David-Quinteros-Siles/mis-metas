package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.domain.RestDay;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "rest_days")
@IdClass(RestDayEntity.Key.class)
class RestDayEntity {

  record Key(UUID userId, LocalDate localDate) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id
  @Column(name = "local_date")
  private LocalDate localDate;

  private boolean resting;
  private int revision;

  protected RestDayEntity() {}

  RestDayEntity(RestDay restDay) {
    userId = restDay.userId();
    localDate = restDay.localDate();
    resting = restDay.resting();
    revision = restDay.revision();
  }

  RestDay toDomain() {
    return new RestDay(userId, localDate, resting, revision);
  }
}
