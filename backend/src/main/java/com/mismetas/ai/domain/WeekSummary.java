package com.mismetas.ai.domain;

import com.mismetas.goal.domain.GoalText;

/** Lo logrado y un paso para la semana siguiente (RF-23.5). */
public record WeekSummary(String text, String nextStep) {

  public WeekSummary {
    text = GoalText.required("text", text, 600);
    nextStep = GoalText.required("nextStep", nextStep, 300);
  }

  @Override
  public String toString() {
    return "WeekSummary[oculto]";
  }
}
