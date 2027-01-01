package com.mismetas.goal.domain;

/**
 * Lo que la persona marca en un día. {@code doneHour} es su hora local, y solo llega al marcar hoy
 * (RF-33.2).
 */
public record Mark(
    CheckInStatus status, boolean skipped, SkipReason reason, String reasonText, Integer doneHour) {

  public Mark {
    if (reason != null && !skipped) {
      throw new InvalidGoalException("reason");
    }
    reasonText = GoalText.optional("reasonText", reasonText, GoalText.SHORT);
    if (reasonText != null && reason != SkipReason.OTHER) {
      throw new InvalidGoalException("reasonText");
    }
    requireHour(doneHour);
  }

  static void requireHour(Integer hour) {
    if (hour != null && (hour < 0 || hour > 23)) {
      throw new InvalidGoalException("doneHour");
    }
  }

  @Override
  public String toString() {
    return "Mark[oculto]";
  }
}
