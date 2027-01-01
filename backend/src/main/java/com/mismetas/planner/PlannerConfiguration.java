package com.mismetas.planner;

import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.planner.application.port.out.PlannerRepositoryPort;
import com.mismetas.planner.application.service.PlannerService;
import com.mismetas.planner.application.service.PurgeTasksService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class PlannerConfiguration {

  @Bean
  PlannerService plannerService(
      PlannerRepositoryPort planner, AreaRepositoryPort areas, SyncLogPort log, ClockPort clock) {
    return new PlannerService(planner, areas, log, clock);
  }

  @Bean
  PurgeTasksService purgeTasksService(
      PlannerRepositoryPort planner, SyncLogPort log, ClockPort clock) {
    return new PurgeTasksService(planner, log, clock);
  }
}
