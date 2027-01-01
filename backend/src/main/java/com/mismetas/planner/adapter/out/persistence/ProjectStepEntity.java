package com.mismetas.planner.adapter.out.persistence;

import com.mismetas.planner.domain.ProjectStep;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "project_steps")
@IdClass(ProjectStepEntity.Key.class)
class ProjectStepEntity {

  record Key(UUID userId, UUID id) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private UUID id;

  @Column(name = "project_id")
  private UUID projectId;

  private String text;

  private int position;

  @Column(name = "planned_on")
  private LocalDate plannedOn;

  @Column(name = "done_on")
  private LocalDate doneOn;

  private boolean removed;

  private int revision;

  protected ProjectStepEntity() {}

  ProjectStepEntity(ProjectStep step) {
    userId = step.userId();
    id = step.id();
    projectId = step.projectId();
    text = step.text();
    position = step.position();
    plannedOn = step.plannedOn();
    doneOn = step.doneOn();
    removed = step.removed();
    revision = step.revision();
  }

  ProjectStep toDomain() {
    return new ProjectStep(
        id, userId, projectId, text, position, plannedOn, doneOn, removed, revision);
  }
}
