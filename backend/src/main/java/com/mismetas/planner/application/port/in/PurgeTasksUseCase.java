package com.mismetas.planner.application.port.in;

import java.util.List;
import java.util.UUID;

/** Quita las tareas hechas hace más de 30 días (S-111). */
public interface PurgeTasksUseCase {

  record OldTask(UUID userId, UUID taskId) {}

  List<OldTask> findOld();

  /** Vuelve a comprobarla: pudo desmarcarse mientras tanto. */
  void purge(OldTask old);
}
