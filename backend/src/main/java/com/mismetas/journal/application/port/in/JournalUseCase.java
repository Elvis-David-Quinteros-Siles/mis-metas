package com.mismetas.journal.application.port.in;

import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.MonthReview;
import java.util.UUID;

/**
 * Repetir un {@code operationId} no repite el cambio: devuelve el estado actual. Los datos no
 * válidos lanzan {@link com.mismetas.goal.domain.InvalidGoalException}.
 */
public interface JournalUseCase {

  /** Con {@code isConflict}, {@code note} es la que ya había y no cambió nada (S-110). */
  record NoteResult(DayNote note, boolean isConflict) {}

  /** {@code baseRevision} es la de la nota que se cambió, o 0 si no había. */
  NoteResult saveNote(UUID operationId, DayNote note, int baseRevision);

  /** Gana la última recibida. */
  MonthReview saveReview(UUID operationId, MonthReview review);
}
