package com.mismetas.planner.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;

/**
 * Día para recordar (RF-31.4). Quitarlo borra su nombre y conserva la fila.
 *
 * @param remindBefore 0, 1 o 7 días antes; nulo, sin recuerdo
 */
public record SpecialDate(
    UUID id,
    UUID userId,
    String name,
    LocalDate date,
    boolean yearly,
    Integer remindBefore,
    boolean removed,
    int revision)
    implements Planned {

  private static final int MAX_NAME = 60;
  private static final Set<Integer> REMINDERS = Set.of(0, 1, 7);

  public SpecialDate {
    name = removed ? "" : GoalText.required("name", name, MAX_NAME);
    PlannerDates.required("date", date);
    if (remindBefore != null && !REMINDERS.contains(remindBefore)) {
      throw new InvalidGoalException("remindBefore");
    }
  }

  @Override
  public SpecialDate withRevision(int newRevision) {
    return new SpecialDate(id, userId, name, date, yearly, remindBefore, removed, newRevision);
  }

  @Override
  public String toString() {
    return "SpecialDate[oculto]";
  }
}
