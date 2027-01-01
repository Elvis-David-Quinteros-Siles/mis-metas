package com.mismetas.planner.domain;

import com.mismetas.goal.domain.GoalText;
import java.time.LocalDate;
import java.util.UUID;

/**
 * Tarea suelta (RF-31.1). Quitarla borra su texto y conserva la fila.
 *
 * @param plannedOn nulo: «Algún día»
 */
public record Task(
    UUID id,
    UUID userId,
    String text,
    LocalDate plannedOn,
    LocalDate doneOn,
    boolean removed,
    int revision)
    implements Planned {

  /** Los que se conserva una tarea hecha (S-111). */
  public static final int DAYS_DONE = 30;

  public Task {
    text = removed ? "" : GoalText.required("text", text, GoalText.SHORT);
    PlannerDates.optional("plannedOn", plannedOn);
    PlannerDates.optional("doneOn", doneOn);
  }

  public boolean wasDoneBefore(LocalDate limit) {
    return doneOn != null && doneOn.isBefore(limit);
  }

  public Task withoutText() {
    return new Task(id, userId, "", plannedOn, doneOn, true, revision);
  }

  @Override
  public Task withRevision(int newRevision) {
    return new Task(id, userId, text, plannedOn, doneOn, removed, newRevision);
  }

  @Override
  public String toString() {
    return "Task[oculto]";
  }
}
