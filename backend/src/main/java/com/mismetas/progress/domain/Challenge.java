package com.mismetas.progress.domain;

import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;

/** Un reto de 21 o 30 días cumplidos (RF-19). {@code end} es nulo mientras está activo. */
public record Challenge(
    UUID id,
    UUID goalId,
    UUID userId,
    int days,
    LocalDate startedOn,
    LocalDate endedOn,
    ChallengeEnd end,
    int revision) {

  private static final Set<Integer> LENGTHS = Set.of(21, 30);

  /** {@code latest} es la fecha más adelantada del mundo (S-05). */
  public static Challenge start(
      UUID id, Goal goal, int days, LocalDate startedOn, LocalDate latest) {
    if (!LENGTHS.contains(days)) {
      throw new InvalidGoalException("days");
    }
    if (startedOn == null || startedOn.isBefore(goal.createdOn()) || startedOn.isAfter(latest)) {
      throw new InvalidGoalException("startedOn");
    }
    return new Challenge(id, goal.id(), goal.userId(), days, startedOn, null, null, 0);
  }

  public boolean isActive() {
    return end == null;
  }

  public Challenge ended(ChallengeEnd how, LocalDate date, LocalDate latest) {
    if (date == null || date.isBefore(startedOn) || date.isAfter(latest)) {
      throw new InvalidGoalException("endedOn");
    }
    return new Challenge(id, goalId, userId, days, startedOn, date, how, revision);
  }

  public Challenge withRevision(int newRevision) {
    return new Challenge(id, goalId, userId, days, startedOn, endedOn, end, newRevision);
  }
}
