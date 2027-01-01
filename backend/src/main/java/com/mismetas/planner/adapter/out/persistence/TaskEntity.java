package com.mismetas.planner.adapter.out.persistence;

import com.mismetas.planner.domain.Task;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "tasks")
@IdClass(TaskEntity.Key.class)
class TaskEntity {

  record Key(UUID userId, UUID id) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private UUID id;

  private String text;

  @Column(name = "planned_on")
  private LocalDate plannedOn;

  @Column(name = "done_on")
  private LocalDate doneOn;

  private boolean removed;

  private int revision;

  protected TaskEntity() {}

  TaskEntity(Task task) {
    userId = task.userId();
    id = task.id();
    text = task.text();
    plannedOn = task.plannedOn();
    doneOn = task.doneOn();
    removed = task.removed();
    revision = task.revision();
  }

  Task toDomain() {
    return new Task(id, userId, text, plannedOn, doneOn, removed, revision);
  }
}
