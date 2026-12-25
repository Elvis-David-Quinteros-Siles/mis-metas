package com.mismetas.goal.adapter.in.schedule;

import com.mismetas.goal.application.port.in.PurgeGoalsUseCase;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
class PurgeGoalsJob {

  private static final Logger LOG = LoggerFactory.getLogger(PurgeGoalsJob.class);

  private final PurgeGoalsUseCase goals;

  PurgeGoalsJob(PurgeGoalsUseCase goals) {
    this.goals = goals;
  }

  @Scheduled(cron = "${mismetas.cleanup-cron}")
  void run() {
    for (var expired : goals.findExpired()) {
      try {
        goals.purge(expired);
      } catch (RuntimeException e) {
        // Una meta con problemas no detiene a las demás; se vuelve a intentar al día siguiente.
        LOG.warn("No se pudo eliminar una meta vencida: {}", e.getClass().getSimpleName());
      }
    }
  }
}
