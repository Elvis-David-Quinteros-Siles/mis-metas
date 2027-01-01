package com.mismetas.goal.domain;

import java.time.DayOfWeek;
import java.util.EnumSet;
import java.util.Set;

/**
 * Cuándo toca una meta: en días fijos o de 1 a 6 veces por semana (RF-27.1).
 *
 * @param weeklyTimes nulo con días fijos. Si no, {@code days} trae los siete, para la app 13
 *     (S-107)
 */
public record Rhythm(Set<DayOfWeek> days, Integer weeklyTimes) {

  private static final int MAX_TIMES = 6;

  public Rhythm {
    if (days == null || days.isEmpty()) {
      throw new InvalidGoalException("days");
    }
    var isPossible =
        weeklyTimes == null
            || weeklyTimes >= 1
                && weeklyTimes <= MAX_TIMES
                && days.containsAll(EnumSet.allOf(DayOfWeek.class));
    if (!isPossible) {
      throw new InvalidGoalException("weeklyTimes");
    }
  }

  public static Rhythm on(Set<DayOfWeek> days) {
    return new Rhythm(days, null);
  }

  public boolean isWeekly() {
    return weeklyTimes != null;
  }
}
