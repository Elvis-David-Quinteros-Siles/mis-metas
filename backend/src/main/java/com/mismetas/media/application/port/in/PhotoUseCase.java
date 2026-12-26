package com.mismetas.media.application.port.in;

import java.util.Optional;
import java.util.UUID;

public interface PhotoUseCase {

  UUID upload(UUID userId, byte[] content);

  /** Vacío si no existe o es de otra persona. */
  Optional<byte[]> open(UUID userId, UUID photoId);
}
