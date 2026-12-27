package com.mismetas.progress;

import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.progress.application.port.out.ChallengeRepositoryPort;
import com.mismetas.progress.application.port.out.RewardRepositoryPort;
import com.mismetas.progress.application.service.ProgressService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class ProgressConfiguration {

  @Bean
  ProgressService progressService(
      GoalRepositoryPort goals,
      ChallengeRepositoryPort challenges,
      RewardRepositoryPort rewards,
      SyncLogPort log,
      ClockPort clock) {
    return new ProgressService(goals, challenges, rewards, log, clock);
  }
}
