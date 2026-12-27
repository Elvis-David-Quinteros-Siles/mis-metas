package com.mismetas.progress.application.port.out;

import com.mismetas.progress.domain.Garden;
import java.util.Optional;
import java.util.UUID;

public interface GardenRepositoryPort {

  /** Vacío si nunca se eliminó una meta con días cumplidos. */
  Optional<Garden> find(UUID userId);
}
