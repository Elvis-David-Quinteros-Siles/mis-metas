package com.mismetas.goal.application.service;

import com.mismetas.goal.application.port.in.PurgeGoalsUseCase;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.PurgedDaysPort;
import com.mismetas.goal.domain.Goal;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import java.util.List;
import org.springframework.transaction.annotation.Transactional;

public class PurgeGoalsService implements PurgeGoalsUseCase {

  private final GoalRepositoryPort goals;
  private final CheckInRepositoryPort checkIns;
  private final PurgedDaysPort purgedDays;
  private final SyncLogPort log;
  private final ClockPort clock;

  public PurgeGoalsService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      PurgedDaysPort purgedDays,
      SyncLogPort log,
      ClockPort clock) {
    this.goals = goals;
    this.checkIns = checkIns;
    this.purgedDays = purgedDays;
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
        .ifPresent(this::purge);
  }

  private void purge(Goal goal) {
    int revision = log.nextRevision(goal.userId());
    int fulfilledDays = checkIns.countFulfilled(goal.id());
    goals.purge(goal, revision);
    if (fulfilledDays > 0) {
      purgedDays.add(goal.userId(), fulfilledDays, revision);
    }
  }
}
