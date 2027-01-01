package com.mismetas.goal.application.service;

import com.mismetas.goal.application.port.in.AreaUseCase;
import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.domain.Area;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class AreaService implements AreaUseCase {

  private final AreaRepositoryPort areas;
  private final SyncLogPort log;
  private final ClockPort clock;

  public AreaService(AreaRepositoryPort areas, SyncLogPort log, ClockPort clock) {
    this.areas = areas;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional
  public Area saveArea(UUID operationId, Area area) {
    var userId = area.userId();
    log.lock(userId);
    var operation = new AppliedOperation(EntityType.AREA, area.id());
    var applied = log.findApplied(userId, operationId);
    if (applied.isPresent()) {
      return applied
          .filter(operation::equals)
          .flatMap(a -> areas.find(userId, area.id()))
          .orElseThrow(() -> new InvalidGoalException("operationId"));
    }
    var saved = area.withRevision(log.apply(userId, operationId, operation, clock.now()));
    areas.save(saved);
    return saved;
  }
}
