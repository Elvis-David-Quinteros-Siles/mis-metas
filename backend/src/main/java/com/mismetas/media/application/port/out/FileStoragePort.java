package com.mismetas.media.application.port.out;

import java.util.Optional;

public interface FileStoragePort {

  void save(String key, byte[] content);

  Optional<byte[]> open(String key);

  /** No falla si el archivo ya no existe. */
  void delete(String key);
}
