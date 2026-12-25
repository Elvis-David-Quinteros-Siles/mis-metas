package com.mismetas.goal.application.service;

import com.mismetas.goal.application.port.in.PurgeGoalsUseCase;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.domain.Goal;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import java.util.List;
import org.springframework.transaction.annotation.Transactional;

public class PurgeGoalsService implements PurgeGoalsUseCase {

  private final GoalRepositoryPort goals;
  private final SyncLogPort log;
  private final ClockPort clock;

  public PurgeGoalsService(GoalRepositoryPort goals, SyncLogPort log, ClockPort clock) {
    this.goals = goals;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional(readOnly = true)
  public List<ExpiredGoal> findExpired() {
    return goals.deletedUntil(clock.now().minus(Goal.TRASH_TIME));
  }

  @Override
  @Transactional
  public void purge(ExpiredGoal expired) {
    log.lock(expired.userId());
    goals
        .find(expired.userId(), expired.goalId())
        .filter(goal -> goal.isExpired(clock.now()))
        .ifPresent(goal -> goals.purge(goal, log.nextRevision(goal.userId())));
  }
}
