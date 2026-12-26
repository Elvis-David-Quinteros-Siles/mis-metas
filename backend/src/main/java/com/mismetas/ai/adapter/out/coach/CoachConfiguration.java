package com.mismetas.ai.adapter.out.coach;

import com.mismetas.ai.application.port.out.GoalCoachPort;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
@EnableConfigurationProperties(CoachProperties.class)
class CoachConfiguration {

  @Bean
  GoalCoachPort goalCoach(CoachProperties properties) {
    return switch (properties.provider()) {
      case OFF -> new NoCoach();
      case FAKE -> new FakeCoach();
      case CLAUDE -> new ClaudeCoach(properties);
    };
  }
}
