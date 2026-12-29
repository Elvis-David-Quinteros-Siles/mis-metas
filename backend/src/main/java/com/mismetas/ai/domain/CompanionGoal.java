package com.mismetas.ai.domain;

import com.mismetas.goal.domain.DayPart;
import java.time.DayOfWeek;
import java.util.Set;

/**
 * Lo único de una meta que se envía a la IA (P-25). Se nombra con un número, nunca con su id.
 *
 * @param traits solo para ordenar el día (P-29); si no, nulo
 */
public record CompanionGoal(
    int number,
    String text,
    Set<DayOfWeek> days,
    DayPart dayPart,
    int fulfilled,
    int scheduled,
    Traits traits) {

  public record Traits(Integer durationMinutes, boolean important, boolean hasMinimalVersion) {}

  @Override
  public String toString() {
    return "CompanionGoal[oculto]";
  }
}
