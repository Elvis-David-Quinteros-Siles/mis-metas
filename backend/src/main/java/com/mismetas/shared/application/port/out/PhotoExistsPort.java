package com.mismetas.shared.application.port.out;

import java.util.UUID;

public interface PhotoExistsPort {

  /** Falso también si la foto es de otra persona. */
  boolean photoExists(UUID userId, UUID photoId);
}
