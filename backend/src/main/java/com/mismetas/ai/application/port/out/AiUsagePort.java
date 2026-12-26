package com.mismetas.ai.application.port.out;

import java.time.LocalDate;
import java.util.UUID;

/** Consultas de IA de cada persona por día (RF-10.3). */
public interface AiUsagePort {

  /** Cuenta una consulta más, solo si no se llegó al límite. Falso si ya no quedan. */
  boolean take(UUID userId, LocalDate date, int limit);

  void giveBack(UUID userId, LocalDate date);

  int used(UUID userId, LocalDate date);
}
