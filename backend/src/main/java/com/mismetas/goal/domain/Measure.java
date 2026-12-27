package com.mismetas.goal.domain;

/** Cómo se cuenta una meta: cantidad (RF-20), duración (RF-21) o ninguna, nunca las dos (S-67). */
public record Measure(Integer target, String unit, Integer durationMinutes) {

  public static final Measure NONE = new Measure(null, null, null);
  public static final int MAX_AMOUNT = 999;
  private static final int UNIT = 20;

  public Measure {
    requireBetween("target", target, 2, MAX_AMOUNT);
    requireBetween("durationMinutes", durationMinutes, 1, 180);
    if (target != null && durationMinutes != null) {
      throw new InvalidGoalException("durationMinutes");
    }
    unit = target == null ? null : GoalText.optional("unit", unit, UNIT);
  }

  private static void requireBetween(String field, Integer value, int min, int max) {
    if (value != null && (value < min || value > max)) {
      throw new InvalidGoalException(field);
    }
  }

  @Override
  public String toString() {
    return "Measure[oculto]";
  }
}
