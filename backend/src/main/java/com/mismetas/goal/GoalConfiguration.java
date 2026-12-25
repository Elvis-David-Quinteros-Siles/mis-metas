package com.mismetas.goal;

import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.service.GoalService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.RevisionPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class GoalConfiguration {

  @Bean
  GoalService goalService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      RevisionPort revisions,
      UserTimeZonePort timeZones,
      ClockPort clock) {
    return new GoalService(goals, checkIns, revisions, timeZones, clock);
  }
}
