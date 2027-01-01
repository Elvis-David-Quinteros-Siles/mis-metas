package com.mismetas.goal.application.port.in;

import com.mismetas.goal.domain.Area;
import java.util.UUID;

public interface AreaUseCase {

  /** Gana la última recibida. Repetir un {@code operationId} devuelve el estado actual. */
  Area saveArea(UUID operationId, Area area);
}
