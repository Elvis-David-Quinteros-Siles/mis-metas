package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.Mark;
import java.time.LocalDate;
import java.util.UUID;

public record RecordCheckInCommand(UUID id, UUID goalId, LocalDate localDate, Mark mark) {}
