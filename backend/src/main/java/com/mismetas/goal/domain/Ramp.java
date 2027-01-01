package com.mismetas.goal.domain;

import java.time.LocalDate;

/**
 * Subir poco a poco la cantidad o la duración (RF-29).
 *
 * @param to valor final
 * @param by aumento de cada vez
 * @param since desde cuándo se cuentan los 7 días cumplidos
 */
public record Ramp(Integer to, Integer by, LocalDate since) {

  public Ramp {
    if (to == null || by == null || by < 1 || by > Measure.MAX_AMOUNT || since == null) {
      throw new InvalidGoalException("ramp");
    }
  }

  /** Queda algo por subir, sin pasar del máximo de esa medida. */
  public boolean fits(Measure measure) {
    return measure.value() != null && to > measure.value() && to <= measure.max();
  }

  @Override
  public String toString() {
    return "Ramp[oculto]";
  }
}
