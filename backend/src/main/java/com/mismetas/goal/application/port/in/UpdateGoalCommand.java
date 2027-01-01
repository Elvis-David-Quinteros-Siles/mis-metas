package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Ramp;
import com.mismetas.goal.domain.Rhythm;
import java.time.LocalDate;
import java.util.UUID;

/** {@code effectiveFrom} solo se usa si cambia el ritmo; {@code pause} es nulo si no se pausa. */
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
    Change<Boolean> quitting,
    Change<Ramp> ramp,
    Change<Rhythm> rhythm,
    LocalDate effectiveFrom,
    Change<LocalDate> restartedOn,
    Pause pause) {

  /** {@code until} es nulo si no tiene fecha final (RF-26.1). */
  public record Pause(LocalDate from, LocalDate until) {}
}
