package com.mismetas.planner.application.service;

import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.planner.application.port.in.PlannerUseCase;
import com.mismetas.planner.application.port.out.PlannerRepositoryPort;
import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Planned;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Supplier;
import org.springframework.transaction.annotation.Transactional;

public class PlannerService implements PlannerUseCase {

  private final PlannerRepositoryPort planner;
  private final AreaRepositoryPort areas;
  private final SyncLogPort log;
  private final ClockPort clock;

  public PlannerService(
      PlannerRepositoryPort planner, AreaRepositoryPort areas, SyncLogPort log, ClockPort clock) {
    this.planner = planner;
    this.areas = areas;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional
  public Project saveProject(UUID operationId, Project project) {
    requirePast("finishedOn", project.finishedOn());
    var userId = project.userId();
    log.lock(userId);
    var operation = new AppliedOperation(EntityType.PROJECT, project.id());
    var current = planner.findProject(userId, project.id());
    if (wasApplied(userId, operationId, operation)
        || current.filter(Project::removed).isPresent()) {
      return current.orElseThrow();
    }
    requireExistingArea(project, current.map(Project::areaId).orElse(null));
    var saved = apply(operationId, operation, project);
    if (project.removed()) {
      // Cada paso lleva su propia revisión, para poder cortar una página entre dos.
      for (var step : planner.stepsOf(userId, project.id())) {
        planner.save(step.withoutText().withRevision(log.nextRevision(userId)));
      }
    }
    return saved;
  }

  @Override
  @Transactional
  public Optional<ProjectStep> saveStep(UUID operationId, ProjectStep step) {
    requirePast("doneOn", step.doneOn());
    log.lock(step.userId());
    var operation = new AppliedOperation(EntityType.PROJECT_STEP, step.id());
    var current = planner.findStep(step.userId(), step.id());
    if (wasApplied(step.userId(), operationId, operation)) {
      return current;
    }
    if (planner.findProject(step.userId(), step.projectId()).filter(p -> !p.removed()).isEmpty()) {
      return Optional.empty();
    }
    if (current.filter(c -> !c.projectId().equals(step.projectId())).isPresent()) {
      throw new InvalidGoalException("projectId");
    }
    return Optional.of(apply(operationId, operation, step));
  }

  @Override
  @Transactional
  public Task saveTask(UUID operationId, Task task) {
    requirePast("doneOn", task.doneOn());
    return save(
        operationId,
        new AppliedOperation(EntityType.TASK, task.id()),
        task,
        () -> planner.findTask(task.userId(), task.id()));
  }

  @Override
  @Transactional
  public SpecialDate saveDate(UUID operationId, SpecialDate date) {
    return save(
        operationId,
        new AppliedOperation(EntityType.SPECIAL_DATE, date.id()),
        date,
        () -> planner.findDate(date.userId(), date.id()));
  }

  @Override
  @Transactional
  public DayFocus saveFocus(UUID operationId, DayFocus focus) {
    return save(
        operationId,
        new AppliedOperation(EntityType.DAY_FOCUS, null, focus.localDate()),
        focus,
        () -> planner.findFocus(focus.userId(), focus.localDate()));
  }

  private <T extends Planned> T save(
      UUID operationId, AppliedOperation operation, T wanted, Supplier<Optional<T>> current) {
    log.lock(wanted.userId());
    return wasApplied(wanted.userId(), operationId, operation)
        ? current.get().orElseThrow()
        : apply(operationId, operation, wanted);
  }

  /** Un {@code operationId} no puede servir para dos cambios distintos. */
  private boolean wasApplied(UUID userId, UUID operationId, AppliedOperation operation) {
    var applied = log.findApplied(userId, operationId);
    if (applied.isPresent() && !applied.get().equals(operation)) {
      throw new InvalidGoalException("operationId");
    }
    return applied.isPresent();
  }

  @SuppressWarnings("unchecked")
  private <T extends Planned> T apply(UUID operationId, AppliedOperation operation, T wanted) {
    var saved =
        wanted.withRevision(log.apply(wanted.userId(), operationId, operation, clock.now()));
    planner.save(saved);
    return (T) saved;
  }

  private void requirePast(String field, LocalDate date) {
    if (date != null && date.isAfter(clock.latestDate())) {
      throw new InvalidGoalException(field);
    }
  }

  /** La misma regla que en las metas: basta con que el área haya existido. */
  private void requireExistingArea(Project project, UUID current) {
    var wanted = project.areaId();
    if (!project.removed()
        && wanted != null
        && !wanted.equals(current)
        && !Area.BUILT_IN.contains(wanted)
        && areas.find(project.userId(), wanted).isEmpty()) {
      throw new InvalidGoalException("areaId");
    }
  }
}
