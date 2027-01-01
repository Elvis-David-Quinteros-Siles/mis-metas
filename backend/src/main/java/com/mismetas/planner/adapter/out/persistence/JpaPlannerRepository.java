package com.mismetas.planner.adapter.out.persistence;

import com.mismetas.planner.application.port.out.PlannerRepositoryPort;
import com.mismetas.planner.domain.DayFocus;
import com.mismetas.planner.domain.Planned;
import com.mismetas.planner.domain.Project;
import com.mismetas.planner.domain.ProjectStep;
import com.mismetas.planner.domain.SpecialDate;
import com.mismetas.planner.domain.Task;
import jakarta.persistence.EntityManager;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import org.springframework.stereotype.Repository;

@Repository
class JpaPlannerRepository implements PlannerRepositoryPort {

  private final EntityManager entities;

  JpaPlannerRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<Project> findProject(UUID userId, UUID id) {
    return find(ProjectEntity.class, new ProjectEntity.Key(userId, id), ProjectEntity::toDomain);
  }

  @Override
  public Optional<ProjectStep> findStep(UUID userId, UUID id) {
    return find(
        ProjectStepEntity.class,
        new ProjectStepEntity.Key(userId, id),
        ProjectStepEntity::toDomain);
  }

  @Override
  public List<ProjectStep> stepsOf(UUID userId, UUID projectId) {
    return entities
        .createQuery(
            """
            from ProjectStepEntity
            where userId = :user and projectId = :project and not removed order by id
            """,
            ProjectStepEntity.class)
        .setParameter("user", userId)
        .setParameter("project", projectId)
        .getResultList()
        .stream()
        .map(ProjectStepEntity::toDomain)
        .toList();
  }

  @Override
  public Optional<Task> findTask(UUID userId, UUID id) {
    return find(TaskEntity.class, new TaskEntity.Key(userId, id), TaskEntity::toDomain);
  }

  @Override
  public List<Task> tasksDoneBefore(LocalDate limit) {
    return entities
        .createQuery("from TaskEntity where doneOn < :limit and not removed", TaskEntity.class)
        .setParameter("limit", limit)
        .getResultList()
        .stream()
        .map(TaskEntity::toDomain)
        .toList();
  }

  @Override
  public Optional<SpecialDate> findDate(UUID userId, UUID id) {
    return find(
        SpecialDateEntity.class,
        new SpecialDateEntity.Key(userId, id),
        SpecialDateEntity::toDomain);
  }

  @Override
  public Optional<DayFocus> findFocus(UUID userId, LocalDate date) {
    return find(
        DayFocusEntity.class, new DayFocusEntity.Key(userId, date), DayFocusEntity::toDomain);
  }

  @Override
  public List<Project> projectsSince(UUID userId, int revision, int limit) {
    return since(ProjectEntity.class, userId, revision, limit, ProjectEntity::toDomain);
  }

  @Override
  public List<ProjectStep> stepsSince(UUID userId, int revision, int limit) {
    return since(ProjectStepEntity.class, userId, revision, limit, ProjectStepEntity::toDomain);
  }

  @Override
  public List<Task> tasksSince(UUID userId, int revision, int limit) {
    return since(TaskEntity.class, userId, revision, limit, TaskEntity::toDomain);
  }

  @Override
  public List<SpecialDate> datesSince(UUID userId, int revision, int limit) {
    return since(SpecialDateEntity.class, userId, revision, limit, SpecialDateEntity::toDomain);
  }

  @Override
  public List<DayFocus> focusSince(UUID userId, int revision, int limit) {
    return since(DayFocusEntity.class, userId, revision, limit, DayFocusEntity::toDomain);
  }

  @Override
  public void save(Planned planned) {
    entities.merge(
        switch (planned) {
          case Project project -> new ProjectEntity(project);
          case ProjectStep step -> new ProjectStepEntity(step);
          case Task task -> new TaskEntity(task);
          case SpecialDate date -> new SpecialDateEntity(date);
          case DayFocus focus -> new DayFocusEntity(focus);
        });
  }

  private <E, T> Optional<T> find(Class<E> type, Object key, Function<E, T> toDomain) {
    return Optional.ofNullable(entities.find(type, key)).map(toDomain);
  }

  private <E, T> List<T> since(
      Class<E> type, UUID userId, int revision, int limit, Function<E, T> toDomain) {
    return entities
        .createQuery(
            "from %s where userId = :user and revision > :revision order by revision"
                .formatted(type.getSimpleName()),
            type)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList()
        .stream()
        .map(toDomain)
        .toList();
  }
}
