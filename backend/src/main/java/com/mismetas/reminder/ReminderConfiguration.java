package com.mismetas.reminder;

import com.mismetas.reminder.application.port.out.ReminderRepositoryPort;
import com.mismetas.reminder.application.service.ReminderService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class ReminderConfiguration {

  @Bean
  ReminderService reminderService(
      ReminderRepositoryPort reminders, SyncLogPort log, ClockPort clock) {
    return new ReminderService(reminders, log, clock);
  }
}
