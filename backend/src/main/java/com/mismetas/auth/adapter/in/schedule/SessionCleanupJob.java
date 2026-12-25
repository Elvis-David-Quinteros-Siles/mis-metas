package com.mismetas.auth.adapter.in.schedule;

import com.mismetas.auth.application.port.in.SessionCleanupUseCase;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
class SessionCleanupJob {

  private final SessionCleanupUseCase cleanup;

  SessionCleanupJob(SessionCleanupUseCase cleanup) {
    this.cleanup = cleanup;
  }

  @Scheduled(cron = "${mismetas.cleanup-cron}")
  void run() {
    cleanup.deleteExpired();
  }
}
