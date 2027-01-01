package com.mismetas.planner.domain;

import com.mismetas.goal.domain.GoalText;
import java.time.LocalDate;
import java.util.UUID;

/**
 * Meta grande (RF-30). Quitarla borra sus textos y conserva la fila.
 *
 * @param finishedOn nulo mientras está en marcha
 */
public record Project(
    UUID id,
    UUID userId,
    String name,
    String why,
    UUID areaId,
    LocalDate dueOn,
    LocalDate finishedOn,
    boolean removed,
    int revision)
    implements Planned {

  public Project {
    name = removed ? "" : GoalText.required("name", name, GoalText.SHORT);
    why = removed ? null : GoalText.optional("why", why, GoalText.LONG);
    PlannerDates.optional("dueOn", dueOn);
    PlannerDates.optional("finishedOn", finishedOn);
  }

  @Override
  public Project withRevision(int newRevision) {
    return new Project(id, userId, name, why, areaId, dueOn, finishedOn, removed, newRevision);
  }

  @Override
  public String toString() {
    return "Project[oculto]";
  }
}
