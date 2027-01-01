package com.mismetas.planner.adapter.in.schedule;

import com.mismetas.planner.application.port.in.PurgeTasksUseCase;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
class PurgeTasksJob {

  private static final Logger LOG = LoggerFactory.getLogger(PurgeTasksJob.class);

  private final PurgeTasksUseCase tasks;

  PurgeTasksJob(PurgeTasksUseCase tasks) {
    this.tasks = tasks;
  }

  @Scheduled(cron = "${mismetas.cleanup-cron}")
  void run() {
    for (var old : tasks.findOld()) {
      try {
        tasks.purge(old);
      } catch (RuntimeException e) {
        // Una con problemas no detiene a las demás; se vuelve a intentar al día siguiente.
        LOG.warn("No se pudo quitar una tarea antigua: {}", e.getClass().getSimpleName());
      }
    }
  }
}
