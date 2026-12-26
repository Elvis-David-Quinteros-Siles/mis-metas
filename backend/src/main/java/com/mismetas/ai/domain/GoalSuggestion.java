package com.mismetas.ai.domain;

import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.DayOfWeek;
import java.util.EnumSet;
import java.util.Set;

/** Una propuesta completa (RF-09.2). No es una meta hasta que la persona la acepta. */
public record GoalSuggestion(
    String text, Set<DayOfWeek> days, DayPart dayPart, String cue, String minimalVersion) {

  public GoalSuggestion {
    text = GoalText.required("text", text, GoalText.SHORT);
    if (days == null || days.isEmpty()) {
      throw new InvalidGoalException("days");
    }
    days = Set.copyOf(days);
    if (dayPart == null) {
      throw new InvalidGoalException("dayPart");
    }
    cue = GoalText.required("cue", cue, GoalText.SHORT);
    minimalVersion = GoalText.required("minimalVersion", minimalVersion, GoalText.SHORT);
  }

  /** Al mejorar no se proponen días ni momento (S-23): van los valores por defecto. */
  public static GoalSuggestion improved(String text, String cue, String minimalVersion) {
    return new GoalSuggestion(
        text, EnumSet.allOf(DayOfWeek.class), DayPart.ANYTIME, cue, minimalVersion);
  }

  @Override
  public String toString() {
    return "GoalSuggestion[oculto]";
  }
}
