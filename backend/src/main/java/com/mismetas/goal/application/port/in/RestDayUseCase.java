package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.RestDay;
import java.time.LocalDate;
import java.util.UUID;

public interface RestDayUseCase {

  /** Gana la última recibida. Repetir un {@code operationId} devuelve el estado actual. */
  RestDay setRestDay(UUID userId, UUID operationId, LocalDate date, boolean resting);
}
