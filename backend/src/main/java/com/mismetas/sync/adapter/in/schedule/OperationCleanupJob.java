package com.mismetas.sync.adapter.in.schedule;

import com.mismetas.sync.application.port.in.OperationCleanupUseCase;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
class OperationCleanupJob {

  private final OperationCleanupUseCase cleanup;

  OperationCleanupJob(OperationCleanupUseCase cleanup) {
    this.cleanup = cleanup;
  }

  @Scheduled(cron = "${mismetas.cleanup-cron}")
  void run() {
    cleanup.deleteOld();
  }
}
