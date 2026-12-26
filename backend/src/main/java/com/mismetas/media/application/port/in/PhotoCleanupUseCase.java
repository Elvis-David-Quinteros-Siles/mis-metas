package com.mismetas.media.application.port.in;

import java.util.List;
import java.util.UUID;

/** Borra las fotos sin meta después de 24 horas y las de cuentas borradas. */
public interface PhotoCleanupUseCase {

  List<UUID> findUnused();

  void delete(UUID photoId);
}
