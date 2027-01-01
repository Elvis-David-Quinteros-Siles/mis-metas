package com.mismetas.journal.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.UUID;

/** Algo agregado a mano a «Lo logré» (RF-34.4). Quitarlo borra su texto y conserva la fila. */
public record Win(UUID id, UUID userId, String text, LocalDate date, boolean removed, int revision)
    implements Entry {

  private static final int MAX_TEXT = 200;
  private static final LocalDate EARLIEST = LocalDate.of(1900, 1, 1);

  public Win {
    text = removed ? "" : GoalText.required("text", text, MAX_TEXT);
    if (date == null || date.isBefore(EARLIEST)) {
      throw new InvalidGoalException("date");
    }
  }

  @Override
  public Win withRevision(int newRevision) {
    return new Win(id, userId, text, date, removed, newRevision);
  }

  @Override
  public String toString() {
    return "Win[oculto]";
  }
}
