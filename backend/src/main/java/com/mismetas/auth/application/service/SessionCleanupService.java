package com.mismetas.auth.application.service;

import com.mismetas.auth.application.port.in.SessionCleanupUseCase;
import com.mismetas.auth.application.port.out.RefreshSessionRepositoryPort;
import com.mismetas.shared.application.port.out.ClockPort;
import org.springframework.transaction.annotation.Transactional;

public class SessionCleanupService implements SessionCleanupUseCase {

  private final RefreshSessionRepositoryPort sessions;
  private final ClockPort clock;

  public SessionCleanupService(RefreshSessionRepositoryPort sessions, ClockPort clock) {
    this.sessions = sessions;
    this.clock = clock;
  }

  @Override
  @Transactional
  public void deleteExpired() {
    sessions.deleteExpiredBefore(clock.now());
  }
}
