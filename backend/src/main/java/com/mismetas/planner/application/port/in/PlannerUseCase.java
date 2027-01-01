package com.mismetas.planner.application.port.in;

import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
import java.util.Optional;
import java.util.UUID;

/**
 * Gana la última operación recibida. Repetir un {@code operationId} no repite el cambio: devuelve
 * el estado actual. Los datos no válidos lanzan {@link
 * com.mismetas.goal.domain.InvalidGoalException}.
 */
public interface PlannerUseCase {

  /** Quitarla quita sus pasos. Una ya quitada no cambia: devuelve cómo está (S-133). */
  Project saveProject(UUID operationId, Project project);

  /** Vacío si su meta grande no existe o ya se quitó. */
  Optional<ProjectStep> saveStep(UUID operationId, ProjectStep step);

  Task saveTask(UUID operationId, Task task);

  SpecialDate saveDate(UUID operationId, SpecialDate date);

  DayFocus saveFocus(UUID operationId, DayFocus focus);
}
