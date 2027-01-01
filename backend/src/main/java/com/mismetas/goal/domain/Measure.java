package com.mismetas.goal.domain;

/** Cómo se cuenta una meta: cantidad (RF-20), duración (RF-21) o ninguna, nunca las dos (S-67). */
public record Measure(Integer target, String unit, Integer durationMinutes) {

  public static final Measure NONE = new Measure(null, null, null);
  public static final int MAX_AMOUNT = 999;
  private static final int MAX_MINUTES = 180;
  private static final int UNIT = 20;

  public Measure {
    requireBetween("target", target, 2, MAX_AMOUNT);
    requireBetween("durationMinutes", durationMinutes, 1, MAX_MINUTES);
    if (target != null && durationMinutes != null) {
      throw new InvalidGoalException("durationMinutes");
    }
    unit = target == null ? null : GoalText.optional("unit", unit, UNIT);
  }

  /** La cantidad o los minutos; nulo si se marca de una vez. */
  public Integer value() {
    return target != null ? target : durationMinutes;
  }

  int max() {
    return target != null ? MAX_AMOUNT : MAX_MINUTES;
  }

  /** Si las dos cuentan lo mismo: cantidad, minutos o nada. */
  public boolean isSameKind(Measure other) {
    return (target == null) == (other.target == null)
        && (durationMinutes == null) == (other.durationMinutes == null);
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
