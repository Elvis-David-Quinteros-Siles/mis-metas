package com.mismetas.goal.application.service;

import com.mismetas.goal.application.port.in.RestDayUseCase;
import com.mismetas.goal.application.port.out.RestDayRepositoryPort;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.RestDay;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import java.time.LocalDate;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class RestDayService implements RestDayUseCase {

  private final RestDayRepositoryPort restDays;
  private final SyncLogPort log;
  private final ClockPort clock;

  public RestDayService(RestDayRepositoryPort restDays, SyncLogPort log, ClockPort clock) {
    this.restDays = restDays;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional
  public RestDay setRestDay(UUID userId, UUID operationId, LocalDate date, boolean resting) {
    log.lock(userId);
    var restDay = RestDay.of(userId, date, resting, WorldDate.latest(clock));
    var operation = AppliedOperation.ofRestDay(date);
    var applied = log.findApplied(userId, operationId);
    if (applied.isPresent()) {
      return applied
          .filter(operation::equals)
          .flatMap(a -> restDays.find(userId, date))
          .orElseThrow(() -> new InvalidGoalException("operationId"));
    }
    var saved = restDay.withRevision(log.apply(userId, operationId, operation, clock.now()));
    restDays.save(saved);
    return saved;
  }
}
