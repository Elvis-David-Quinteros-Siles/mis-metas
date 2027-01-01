package com.mismetas.goal.domain;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Collections;
import java.util.EnumSet;
import java.util.Set;

/**
 * Días programados desde una fecha. Sin días, la meta estaba en «Borradas» (RF-05.6) o en pausa.
 *
 * @param weeklyTimes nulo con días fijos o sin días
 */
public record Schedule(LocalDate effectiveFrom, Set<DayOfWeek> days, Integer weeklyTimes) {

  private static final int ALL_DAYS = 127;

  public Schedule {
    var ordered = EnumSet.noneOf(DayOfWeek.class);
    ordered.addAll(days);
    days = Collections.unmodifiableSet(ordered);
  }

  public Schedule(LocalDate effectiveFrom, Set<DayOfWeek> days) {
    this(effectiveFrom, days, null);
  }

  Schedule(LocalDate effectiveFrom, Rhythm rhythm) {
    this(effectiveFrom, rhythm.days(), rhythm.weeklyTimes());
  }

  /** Bit 0 = lunes … bit 6 = domingo. */
  public static Schedule ofMask(LocalDate effectiveFrom, int mask, Integer weeklyTimes) {
    if (mask < 0 || mask > ALL_DAYS) {
      throw new IllegalArgumentException("Máscara de días imposible");
    }
    var days = EnumSet.noneOf(DayOfWeek.class);
    for (var day : DayOfWeek.values()) {
      if ((mask & bit(day)) != 0) {
        days.add(day);
      }
    }
    return new Schedule(effectiveFrom, days, weeklyTimes);
  }

  public int daysMask() {
    return days.stream().mapToInt(Schedule::bit).sum();
  }

  private static int bit(DayOfWeek day) {
    return 1 << day.ordinal();
  }
}
