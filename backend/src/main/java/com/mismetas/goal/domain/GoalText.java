package com.mismetas.goal.domain;

/** Límites de lo que se escribe en una meta (S-08). */
public final class GoalText {

  public static final int SHORT = 120;
  public static final int LONG = 300;

  private GoalText() {}

  /** Sin espacios en los extremos, o nulo si no hay nada escrito. */
  public static String optional(String field, String value, int max) {
    if (value == null || value.isBlank()) {
      return null;
    }
    var clean = value.strip();
    // PostgreSQL no admite el carácter nulo.
    if (clean.codePointCount(0, clean.length()) > max || clean.indexOf('\0') >= 0) {
      throw new InvalidGoalException(field);
    }
    return clean;
  }

  public static String required(String field, String value, int max) {
    var clean = optional(field, value, max);
    if (clean == null) {
      throw new InvalidGoalException(field);
    }
    return clean;
  }
}
