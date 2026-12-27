package com.mismetas.goal.domain;

import java.time.LocalDate;
import java.util.UUID;

/** Una fecha sin metas (RF-16.1). Quitar el descanso guarda {@code resting} falso. */
public record RestDay(UUID userId, LocalDate localDate, boolean resting, int revision) {

  private static final LocalDate EARLIEST = LocalDate.of(2000, 1, 1);

  /** {@code today} es la fecha más adelantada del mundo (S-05). Se puede tomar para mañana. */
  public static RestDay of(UUID userId, LocalDate date, boolean resting, LocalDate today) {
    if (date == null || date.isBefore(EARLIEST) || date.isAfter(today.plusDays(1))) {
      throw new InvalidGoalException("localDate");
    }
    return new RestDay(userId, date, resting, 0);
  }

  public RestDay withRevision(int newRevision) {
    return new RestDay(userId, localDate, resting, newRevision);
  }
}
