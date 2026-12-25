package com.mismetas.sync.application.port.in;

import java.util.UUID;

public interface ChangesUseCase {

  /** Cambios con revisión mayor que {@code sinceRevision}; {@code first} se ajusta a 1–500. */
  ChangeSet changes(UUID userId, int sinceRevision, int first);
}
