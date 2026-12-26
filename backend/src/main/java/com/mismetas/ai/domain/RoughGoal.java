package com.mismetas.ai.domain;

import com.mismetas.goal.domain.GoalText;

/** La meta que se quiere hacer más concreta (RF-10.1). */
public record RoughGoal(String text, String why) {

  public RoughGoal {
    text = GoalText.required("text", text, GoalText.SHORT);
    why = GoalText.optional("why", why, GoalText.LONG);
  }

  @Override
  public String toString() {
    return "RoughGoal[oculto]";
  }
}
