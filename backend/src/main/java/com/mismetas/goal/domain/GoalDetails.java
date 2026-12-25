package com.mismetas.goal.domain;

import java.util.UUID;

/** Lo que la persona escribe de una meta. Los textos se guardan sin espacios en los extremos. */
public record GoalDetails(
    String text, DayPart dayPart, String cue, String why, String minimalVersion, UUID photoId) {

  private static final int SHORT_TEXT = 120;
  private static final int LONG_TEXT = 300;

  public GoalDetails {
    text = clean("text", text, SHORT_TEXT);
    if (text == null) {
      throw new InvalidGoalException("text");
    }
    if (dayPart == null) {
      throw new InvalidGoalException("dayPart");
    }
    cue = clean("cue", cue, SHORT_TEXT);
    why = clean("why", why, LONG_TEXT);
    minimalVersion = clean("minimalVersion", minimalVersion, SHORT_TEXT);
  }

  private static String clean(String field, String value, int max) {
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

  @Override
  public String toString() {
    return "GoalDetails[oculto]";
  }
}
