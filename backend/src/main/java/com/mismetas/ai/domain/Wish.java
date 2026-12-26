package com.mismetas.ai.domain;

import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.GoalText;

/** Lo que la persona quiere lograr, por qué y cuándo tiene tiempo (RF-02.1, RF-09.1). */
public record Wish(String text, String why, DayPart availableAt) {

  public Wish {
    text = GoalText.required("wish", text, GoalText.LONG);
    why = GoalText.optional("why", why, GoalText.LONG);
    availableAt = availableAt == null ? DayPart.ANYTIME : availableAt;
  }

  @Override
  public String toString() {
    return "Wish[oculto]";
  }
}
