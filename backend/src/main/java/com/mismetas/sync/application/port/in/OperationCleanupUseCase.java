package com.mismetas.sync.application.port.in;

public interface OperationCleanupUseCase {

  /** Olvida las operaciones aplicadas hace más de 90 días. */
  void deleteOld();
}
