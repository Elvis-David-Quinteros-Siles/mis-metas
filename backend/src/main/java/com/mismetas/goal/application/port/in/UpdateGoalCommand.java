package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.DayPart;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;

/** {@code effectiveFrom} solo se usa si cambian los días; {@code pause} es nulo si no se pausa. */
public record UpdateGoalCommand(
    UUID id,
    int baseRevision,
    Change<String> text,
    Change<DayPart> dayPart,
    Change<String> cue,
    Change<String> why,
    Change<String> minimalVersion,
    Change<UUID> photoId,
    Change<Integer> target,
    Change<String> unit,
    Change<Integer> durationMinutes,
    Change<Boolean> important,
    Change<UUID> areaId,
    Change<Set<DayOfWeek>> days,
    LocalDate effectiveFrom,
    Change<LocalDate> restartedOn,
    Pause pause) {

  /** {@code until} es nulo si no tiene fecha final (RF-26.1). */
  public record Pause(LocalDate from, LocalDate until) {}
}
