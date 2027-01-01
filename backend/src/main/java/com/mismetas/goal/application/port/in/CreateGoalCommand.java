package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.Rhythm;
import java.time.LocalDate;
import java.util.UUID;

public record CreateGoalCommand(
    UUID id, GoalDetails details, Rhythm rhythm, LocalDate effectiveFrom) {}
