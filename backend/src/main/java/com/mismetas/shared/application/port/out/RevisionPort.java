package com.mismetas.shared.application.port.out;

import java.util.UUID;

/** Número que ordena los cambios de cada persona. */
public interface RevisionPort {

  /** Hace esperar a otras escrituras de la misma persona hasta que termine la transacción. */
  void lock(UUID userId);

  int next(UUID userId);
}
