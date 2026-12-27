package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.CheckInStatus;
import java.time.LocalDate;
import java.util.UUID;

public record RecordCheckInCommand(
    UUID id, UUID goalId, LocalDate localDate, CheckInStatus status, boolean skipped) {}
