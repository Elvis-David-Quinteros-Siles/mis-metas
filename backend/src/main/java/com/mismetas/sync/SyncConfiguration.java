package com.mismetas.sync;

import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.RestDayRepositoryPort;
import com.mismetas.journal.application.port.out.JournalRepositoryPort;
import com.mismetas.planner.application.port.out.PlannerRepositoryPort;
import com.mismetas.progress.application.port.out.ChallengeRepositoryPort;
import com.mismetas.progress.application.port.out.GardenRepositoryPort;
import com.mismetas.progress.application.port.out.RewardRepositoryPort;
import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.sync.application.port.out.ChangedKindsPort;
import com.mismetas.sync.application.service.ChangesService;
import com.mismetas.sync.application.service.OperationCleanupService;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class SyncConfiguration {

  @Bean
  ChangesService changesService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      RestDayRepositoryPort restDays,
      RewardRepositoryPort rewards,
      ChallengeRepositoryPort challenges,
      AreaRepositoryPort areas,
      PlannerRepositoryPort planner,
      JournalRepositoryPort journal,
      GardenRepositoryPort gardens,
      ReminderRepositoryPort reminders,
      ChangedKindsPort changedKinds,
      SyncLogPort log) {
    return new ChangesService(
        goals,
        checkIns,
        restDays,
        rewards,
        challenges,
        areas,
        planner,
        journal,
        gardens,
        reminders,
        changedKinds,
        log);
  }

  @Bean
  OperationCleanupService operationCleanupService(SyncLogPort log, ClockPort clock) {
    return new OperationCleanupService(log, clock);
  }
}
