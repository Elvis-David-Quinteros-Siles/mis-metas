package com.mismetas.sync;

import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.sync.application.service.ChangesService;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class SyncConfiguration {

  @Bean
  ChangesService changesService(GoalRepositoryPort goals, CheckInRepositoryPort checkIns) {
    return new ChangesService(goals, checkIns);
  }
}
