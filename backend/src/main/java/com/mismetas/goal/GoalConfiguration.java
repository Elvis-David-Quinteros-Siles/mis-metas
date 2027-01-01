package com.mismetas.goal;

import com.mismetas.goal.application.port.out.AreaRepositoryPort;
import com.mismetas.goal.application.port.out.CheckInRepositoryPort;
import com.mismetas.goal.application.port.out.GoalRepositoryPort;
import com.mismetas.goal.application.port.out.PurgedDaysPort;
import com.mismetas.goal.application.port.out.RestDayRepositoryPort;
import com.mismetas.goal.application.service.AreaService;
import com.mismetas.goal.application.service.GoalService;
import com.mismetas.goal.application.service.PurgeGoalsService;
import com.mismetas.goal.application.service.RestDayService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.PhotoExistsPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class GoalConfiguration {

  @Bean
  GoalService goalService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      AreaRepositoryPort areas,
      SyncLogPort log,
      UserTimeZonePort timeZones,
      PhotoExistsPort photos,
      ClockPort clock) {
    return new GoalService(goals, checkIns, areas, log, timeZones, photos, clock);
  }

  @Bean
  AreaService areaService(AreaRepositoryPort areas, SyncLogPort log, ClockPort clock) {
    return new AreaService(areas, log, clock);
  }

  @Bean
  RestDayService restDayService(RestDayRepositoryPort restDays, SyncLogPort log, ClockPort clock) {
    return new RestDayService(restDays, log, clock);
  }

  @Bean
  PurgeGoalsService purgeGoalsService(
      GoalRepositoryPort goals,
      CheckInRepositoryPort checkIns,
      PurgedDaysPort purgedDays,
      SyncLogPort log,
      ClockPort clock) {
    return new PurgeGoalsService(goals, checkIns, purgedDays, log, clock);
  }
}
