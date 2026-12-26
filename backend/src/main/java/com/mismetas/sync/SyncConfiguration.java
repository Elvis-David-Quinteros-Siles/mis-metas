package com.mismetas.sync;

import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.sync.application.service.ChangesService;
import com.mismetas.sync.application.service.OperationCleanupService;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class SyncConfiguration {

  @Bean
  ChangesService changesService(
      GoalRepositoryPort goals, CheckInRepositoryPort checkIns, ReminderRepositoryPort reminders) {
    return new ChangesService(goals, checkIns, reminders);
  }

  @Bean
  OperationCleanupService operationCleanupService(SyncLogPort log, ClockPort clock) {
    return new OperationCleanupService(log, clock);
  }
}
