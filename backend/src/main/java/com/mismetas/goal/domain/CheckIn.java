package com.mismetas.goal.domain;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Resultado de una meta en una fecha local. {@code skipped} es «Hoy no puedo» y solo acompaña a
 * {@code NONE}: así lo entiende también la app 8 (S-73).
 */
public record CheckIn(
    UUID id,
    UUID goalId,
    UUID userId,
    LocalDate localDate,
    CheckInStatus status,
    boolean skipped,
    int revision) {

  public CheckIn {
    if (skipped && status != CheckInStatus.NONE) {
      throw new InvalidGoalException("skipped");
    }
  }

  public static CheckIn record(
      UUID id, Goal goal, LocalDate date, CheckInStatus status, boolean skipped, LocalDate latest) {
    if (date == null || date.isBefore(goal.createdOn()) || date.isAfter(latest)) {
      throw new InvalidGoalException("localDate");
    }
    return new CheckIn(id, goal.id(), goal.userId(), date, status, skipped, 0);
  }

  public CheckIn withStatus(CheckInStatus newStatus, boolean newSkipped) {
    return new CheckIn(id, goalId, userId, localDate, newStatus, newSkipped, revision);
  }

  public CheckIn withRevision(int newRevision) {
    return new CheckIn(id, goalId, userId, localDate, status, skipped, newRevision);
  }
}
