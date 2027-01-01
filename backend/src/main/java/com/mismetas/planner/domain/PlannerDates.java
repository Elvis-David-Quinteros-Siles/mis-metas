package com.mismetas.planner.domain;

import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;

/** Fechas que una persona puede planear. */
final class PlannerDates {

  private static final LocalDate EARLIEST = LocalDate.of(1900, 1, 1);
  private static final LocalDate LATEST = LocalDate.of(2200, 12, 31);

  private PlannerDates() {}

  static LocalDate optional(String field, LocalDate date) {
    if (date != null && (date.isBefore(EARLIEST) || date.isAfter(LATEST))) {
      throw new InvalidGoalException(field);
    }
    return date;
  }

  static LocalDate required(String field, LocalDate date) {
    if (date == null) {
      throw new InvalidGoalException(field);
    }
    return optional(field, date);
  }
}
