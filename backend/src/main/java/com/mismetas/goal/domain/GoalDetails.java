package com.mismetas.goal.domain;

import java.util.UUID;

/**
 * Lo que la persona escribe de una meta. Los textos se guardan sin espacios en los extremos.
 *
 * @param quitting hábito para dejar: se marca cada día logrado (RF-28)
 * @param ramp nulo si no sube poco a poco
 */
public record GoalDetails(
    String text,
    DayPart dayPart,
    String cue,
    String why,
    String minimalVersion,
    UUID photoId,
    Measure measure,
    boolean important,
    UUID areaId,
    boolean quitting,
    Ramp ramp) {

  public GoalDetails {
    text = GoalText.required("text", text, GoalText.SHORT);
    if (dayPart == null) {
      throw new InvalidGoalException("dayPart");
    }
    cue = GoalText.optional("cue", cue, GoalText.SHORT);
    why = GoalText.optional("why", why, GoalText.LONG);
    minimalVersion = GoalText.optional("minimalVersion", minimalVersion, GoalText.SHORT);
    if (quitting && (measure.value() != null || minimalVersion != null)) {
      throw new InvalidGoalException("quitting");
    }
    if (ramp != null && !ramp.fits(measure)) {
      throw new InvalidGoalException("ramp");
    }
  }

  /** Una meta que se marca de una vez. */
  public GoalDetails(
      String text, DayPart dayPart, String cue, String why, String minimalVersion, UUID photoId) {
    this(text, dayPart, cue, why, minimalVersion, photoId, Measure.NONE, false, null, false, null);
  }

  @Override
  public String toString() {
    return "GoalDetails[oculto]";
  }
}
