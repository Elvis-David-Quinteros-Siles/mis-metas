package com.mismetas.planner.adapter.out.persistence;

import com.mismetas.planner.domain.Project;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "projects")
@IdClass(ProjectEntity.Key.class)
class ProjectEntity {

  record Key(UUID userId, UUID id) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private UUID id;

  private String name;

  private String why;

  @Column(name = "area_id")
  private UUID areaId;

  @Column(name = "due_on")
  private LocalDate dueOn;

  @Column(name = "finished_on")
  private LocalDate finishedOn;

  private boolean removed;

  private int revision;

  protected ProjectEntity() {}

  ProjectEntity(Project project) {
    userId = project.userId();
    id = project.id();
    name = project.name();
    why = project.why();
    areaId = project.areaId();
    dueOn = project.dueOn();
    finishedOn = project.finishedOn();
    removed = project.removed();
    revision = project.revision();
  }

  Project toDomain() {
    return new Project(id, userId, name, why, areaId, dueOn, finishedOn, removed, revision);
  }
}
