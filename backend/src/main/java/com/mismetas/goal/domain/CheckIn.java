package com.mismetas.goal.domain;

import java.time.LocalDate;
import java.util.UUID;

/** Resultado de una meta en una fecha local. */
public record CheckIn(
    UUID id, UUID goalId, UUID userId, LocalDate localDate, CheckInStatus status, int revision) {

  public static CheckIn record(
      UUID id, Goal goal, LocalDate date, CheckInStatus status, LocalDate latest) {
    if (date == null || date.isBefore(goal.createdOn()) || date.isAfter(latest)) {
      throw new InvalidGoalException("localDate");
    }
    return new CheckIn(id, goal.id(), goal.userId(), date, status, 0);
  }

  public CheckIn withStatus(CheckInStatus newStatus) {
    return new CheckIn(id, goalId, userId, localDate, newStatus, revision);
  }

  public CheckIn withRevision(int newRevision) {
    return new CheckIn(id, goalId, userId, localDate, status, newRevision);
  }
}
