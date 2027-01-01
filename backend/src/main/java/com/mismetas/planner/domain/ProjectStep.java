package com.mismetas.planner.domain;

import com.mismetas.goal.domain.GoalText;
import java.time.LocalDate;
import java.util.UUID;

/** Parte de una meta grande. Quitarla borra su texto y conserva la fila. */
public record ProjectStep(
    UUID id,
    UUID userId,
    UUID projectId,
    String text,
    int position,
    LocalDate plannedOn,
    LocalDate doneOn,
    boolean removed,
    int revision)
    implements Planned {

  public ProjectStep {
    text = removed ? "" : GoalText.required("text", text, GoalText.SHORT);
    PlannerDates.optional("plannedOn", plannedOn);
    PlannerDates.optional("doneOn", doneOn);
  }

  public ProjectStep withoutText() {
    return new ProjectStep(id, userId, projectId, "", position, plannedOn, doneOn, true, revision);
  }

  @Override
  public ProjectStep withRevision(int newRevision) {
    return new ProjectStep(
        id, userId, projectId, text, position, plannedOn, doneOn, removed, newRevision);
  }

  @Override
  public String toString() {
    return "ProjectStep[oculto]";
  }
}
