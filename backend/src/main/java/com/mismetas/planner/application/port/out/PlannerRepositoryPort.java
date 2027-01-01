package com.mismetas.planner.application.port.out;

import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Planned;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Las listas de cambios van en orden de revisión. */
public interface PlannerRepositoryPort {

  Optional<Project> findProject(UUID userId, UUID id);

  Optional<ProjectStep> findStep(UUID userId, UUID id);

  /** Los que no se han quitado. */
  List<ProjectStep> stepsOf(UUID userId, UUID projectId);

  Optional<Task> findTask(UUID userId, UUID id);

  /** De todas las personas, las que no se han quitado. */
  List<Task> tasksDoneBefore(LocalDate limit);

  Optional<SpecialDate> findDate(UUID userId, UUID id);

  Optional<DayFocus> findFocus(UUID userId, LocalDate date);

  List<Project> projectsSince(UUID userId, int revision, int limit);

  List<ProjectStep> stepsSince(UUID userId, int revision, int limit);

  List<Task> tasksSince(UUID userId, int revision, int limit);

  List<SpecialDate> datesSince(UUID userId, int revision, int limit);

  List<DayFocus> focusSince(UUID userId, int revision, int limit);

  void save(Planned planned);
}
