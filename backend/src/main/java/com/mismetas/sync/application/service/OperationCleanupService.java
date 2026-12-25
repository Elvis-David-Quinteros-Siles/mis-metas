package com.mismetas.sync.application.service;

import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.sync.application.port.in.OperationCleanupUseCase;
import java.time.Duration;
import org.springframework.transaction.annotation.Transactional;

public class OperationCleanupService implements OperationCleanupUseCase {

  private static final Duration MEMORY = Duration.ofDays(90);

  private final SyncLogPort log;
  private final ClockPort clock;

  public OperationCleanupService(SyncLogPort log, ClockPort clock) {
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional
  public void deleteOld() {
    log.deleteAppliedBefore(clock.now().minus(MEMORY));
  }
}
