package com.mismetas.ai;

import com.mismetas.ai.application.port.out.AiUsagePort;
import com.mismetas.ai.application.port.out.GoalCoachPort;
import com.mismetas.ai.application.service.CoachService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class AiConfiguration {

  @Bean
  CoachService coachService(
      GoalCoachPort coach,
      AiUsagePort usage,
      UserTimeZonePort zones,
      ClockPort clock,
      @Value("${mismetas.ai.daily-limit}") int dailyLimit) {
    return new CoachService(coach, usage, zones, clock, dailyLimit);
  }
}
