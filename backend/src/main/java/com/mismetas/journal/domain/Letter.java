package com.mismetas.journal.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.UUID;

/**
 * Un texto cerrado hasta una fecha (RF-34.1). No se edita; quitarla borra su texto y conserva la
 * fila.
 *
 * @param openedOn nulo mientras sigue cerrada
 */
public record Letter(
    UUID id,
    UUID userId,
    String text,
    LocalDate writtenOn,
    LocalDate openOn,
    LocalDate openedOn,
    boolean removed,
    int revision)
    implements Entry {

  private static final int MAX_TEXT = 2000;
  private static final int MIN_DAYS = 7;
  private static final int MAX_YEARS = 5;
  private static final LocalDate EARLIEST = LocalDate.of(2000, 1, 1);

  public Letter {
    text = removed ? "" : GoalText.required("text", text, MAX_TEXT);
    if (writtenOn == null || writtenOn.isBefore(EARLIEST)) {
      throw new InvalidGoalException("writtenOn");
    }
    if (openOn == null
        || openOn.isBefore(writtenOn.plusDays(MIN_DAYS))
        || openOn.isAfter(writtenOn.plusYears(MAX_YEARS))) {
      throw new InvalidGoalException("openOn");
    }
    if (openedOn != null && openedOn.isBefore(openOn)) {
      throw new InvalidGoalException("openedOn");
    }
  }

  public static Letter closed(
      UUID id, UUID userId, String text, LocalDate writtenOn, LocalDate openOn) {
    return new Letter(id, userId, text, writtenOn, openOn, null, false, 0);
  }

  public boolean isOpened() {
    return openedOn != null;
  }

  public Letter opened(LocalDate date) {
    return new Letter(id, userId, text, writtenOn, openOn, date, removed, revision);
  }

  public Letter withoutText() {
    return new Letter(id, userId, "", writtenOn, openOn, openedOn, true, revision);
  }

  @Override
  public Letter withRevision(int newRevision) {
    return new Letter(id, userId, text, writtenOn, openOn, openedOn, removed, newRevision);
  }

  @Override
  public String toString() {
    return "Letter[oculto]";
  }
}
