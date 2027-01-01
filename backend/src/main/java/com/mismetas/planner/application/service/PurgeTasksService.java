package com.mismetas.planner.application.service;

import com.mismetas.planner.application.port.in.PurgeTasksUseCase;
import com.mismetas.planner.application.port.out.PlannerRepositoryPort;
import com.mismetas.planner.domain.Task;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import org.springframework.transaction.annotation.Transactional;

public class PurgeTasksService implements PurgeTasksUseCase {

  private final PlannerRepositoryPort planner;
  private final SyncLogPort log;
  private final ClockPort clock;

  public PurgeTasksService(PlannerRepositoryPort planner, SyncLogPort log, ClockPort clock) {
    this.planner = planner;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional(readOnly = true)
  public List<OldTask> findOld() {
    return planner.tasksDoneBefore(limit()).stream()
        .map(task -> new OldTask(task.userId(), task.id()))
        .toList();
  }

  @Override
  @Transactional
  public void purge(OldTask old) {
    log.lock(old.userId());
    planner
        .findTask(old.userId(), old.taskId())
        .filter(task -> !task.removed() && task.wasDoneBefore(limit()))
        .ifPresent(
            task -> planner.save(task.withoutText().withRevision(log.nextRevision(old.userId()))));
  }

  private LocalDate limit() {
    return LocalDate.ofInstant(clock.now(), ZoneOffset.UTC).minusDays(Task.DAYS_DONE);
  }
}
