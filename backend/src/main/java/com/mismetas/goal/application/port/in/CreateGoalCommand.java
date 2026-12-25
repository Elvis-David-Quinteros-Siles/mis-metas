package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.GoalDetails;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;

public record CreateGoalCommand(
    UUID id, GoalDetails details, Set<DayOfWeek> days, LocalDate effectiveFrom) {}
