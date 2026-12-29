package com.mismetas.goal.application.port.out;

import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;

/** Lee las metas de una persona entre dos fechas, ambas incluidas. */
public interface GoalWeekPort {

  /** Sin las borradas, de la más antigua a la más nueva. */
  List<Goal> activeGoals(UUID userId);

  List<CheckIn> checkIns(UUID userId, LocalDate from, LocalDate to);

  Set<LocalDate> restDays(UUID userId, LocalDate from, LocalDate to);
}
