package com.mismetas.media.application.port.out;

import com.mismetas.media.domain.Photo;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PhotoRepositoryPort {

  void insert(Photo photo);

  Optional<Photo> find(UUID userId, UUID id);

  /** Fotos sin meta creadas antes de {@code limit}, o de una cuenta borrada. */
  List<UUID> findUnused(Instant limit);

  /** Devuelve la clave del archivo, o vacío si la foto ya no existe o ahora tiene meta. */
  Optional<String> deleteIfUnused(UUID id);
}
