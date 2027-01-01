package com.mismetas.goal.application.port.in;

import java.time.LocalDate;
import java.util.UUID;

public record AddAmountCommand(
    UUID id, UUID goalId, LocalDate localDate, int delta, Integer doneHour) {}
