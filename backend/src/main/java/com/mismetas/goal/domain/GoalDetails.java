package com.mismetas.goal.domain;

import java.util.UUID;

/** Lo que la persona escribe de una meta. Los textos se guardan sin espacios en los extremos. */
public record GoalDetails(
    String text, DayPart dayPart, String cue, String why, String minimalVersion, UUID photoId) {

  public GoalDetails {
    text = GoalText.required("text", text, GoalText.SHORT);
    if (dayPart == null) {
      throw new InvalidGoalException("dayPart");
    }
    cue = GoalText.optional("cue", cue, GoalText.SHORT);
    why = GoalText.optional("why", why, GoalText.LONG);
    minimalVersion = GoalText.optional("minimalVersion", minimalVersion, GoalText.SHORT);
  }

  @Override
  public String toString() {
    return "GoalDetails[oculto]";
  }
}
