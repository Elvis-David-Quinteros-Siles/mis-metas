package com.mismetas.media.domain;

import java.time.Duration;
import java.time.Instant;
import java.util.Objects;
import java.util.UUID;

/** Una foto guardada. El archivo está aparte, bajo una clave aleatoria. */
public record Photo(UUID id, UUID userId, String storageKey, int sizeBytes, Instant createdAt) {

  /** El servidor convierte todas las fotos (S-21). */
  public static final String MIME_TYPE = "image/jpeg";

  public static final int MAX_UPLOAD_BYTES = 5 * 1024 * 1024;

  /** Tiempo para asociar a una meta una foto recién subida. */
  public static final Duration UNUSED_TIME = Duration.ofHours(24);

  public Photo {
    Objects.requireNonNull(id);
    Objects.requireNonNull(userId);
    Objects.requireNonNull(storageKey);
    Objects.requireNonNull(createdAt);
  }
}
