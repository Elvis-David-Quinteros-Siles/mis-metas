package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.DayPart;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;

/** {@code effectiveFrom} solo se usa si cambian los días. */
public record UpdateGoalCommand(
    UUID id,
    int baseRevision,
    Change<String> text,
    Change<DayPart> dayPart,
    Change<String> cue,
    Change<String> why,
    Change<String> minimalVersion,
    Change<UUID> photoId,
    Change<Set<DayOfWeek>> days,
    LocalDate effectiveFrom,
    Change<LocalDate> restartedOn) {}
