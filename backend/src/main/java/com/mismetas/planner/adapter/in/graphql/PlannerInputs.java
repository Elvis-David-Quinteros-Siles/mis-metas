package com.mismetas.planner.adapter.in.graphql;

import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** Lo que envía la app. Ninguno se puede escribir en un registro con sus textos (RNF-15). */
final class PlannerInputs {

  private static final String HIDDEN = "[oculto]";

  private PlannerInputs() {}

  record ProjectInput(
      UUID id,
      String name,
      String why,
      UUID areaId,
      LocalDate dueOn,
      LocalDate finishedOn,
      Boolean removed) {

    Project toDomain(UUID userId) {
      return new Project(id, userId, name, why, areaId, dueOn, finishedOn, isTrue(removed), 0);
    }

    @Override
    public String toString() {
      return HIDDEN;
    }
  }

  record ProjectStepInput(
      UUID id,
      UUID projectId,
      String text,
      int position,
      LocalDate plannedOn,
      LocalDate doneOn,
      Boolean removed) {

    ProjectStep toDomain(UUID userId) {
      return new ProjectStep(
          id, userId, projectId, text, position, plannedOn, doneOn, isTrue(removed), 0);
    }

    @Override
    public String toString() {
      return HIDDEN;
    }
  }

  record TaskInput(UUID id, String text, LocalDate plannedOn, LocalDate doneOn, Boolean removed) {

    Task toDomain(UUID userId) {
      return new Task(id, userId, text, plannedOn, doneOn, isTrue(removed), 0);
    }

    @Override
    public String toString() {
      return HIDDEN;
    }
  }

  record SpecialDateInput(
      UUID id, String name, LocalDate date, boolean yearly, Integer remindBefore, Boolean removed) {

    SpecialDate toDomain(UUID userId) {
      return new SpecialDate(id, userId, name, date, yearly, remindBefore, isTrue(removed), 0);
    }

    @Override
    public String toString() {
      return HIDDEN;
    }
  }

  record DayFocusInput(LocalDate localDate, List<UUID> itemIds) {

    DayFocus toDomain(UUID userId) {
      return new DayFocus(userId, localDate, itemIds, 0);
    }
  }

  private static boolean isTrue(Boolean value) {
    return Boolean.TRUE.equals(value);
  }
}
