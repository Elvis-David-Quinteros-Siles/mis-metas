package com.mismetas.journal.application.port.in;

import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Letter;
import com.mismetas.journal.domain.MonthReview;
import com.mismetas.journal.domain.Win;
import java.time.LocalDate;
import java.util.Optional;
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

  /** Con {@code isConflict}, ya había una carta con ese id y no cambió. */
  record LetterResult(Letter letter, boolean isConflict) {}

  /** Una carta escrita no cambia (RF-34.2). */
  LetterResult writeLetter(UUID operationId, Letter letter);

  /** Vacío si no existe. Ya abierta o quitada, queda como estaba. */
  Optional<Letter> openLetter(UUID userId, UUID operationId, UUID id, LocalDate openedOn);

  /** Vacío si no existe. */
  Optional<Letter> removeLetter(UUID userId, UUID operationId, UUID id);

  /** Gana el último recibido. */
  Win saveWin(UUID operationId, Win win);
}
