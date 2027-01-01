package com.mismetas.journal.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.Objects;
import java.util.UUID;

/** La nota y el ánimo de una fecha, cada uno opcional. Borrada, queda vacía. */
public record DayNote(UUID userId, LocalDate localDate, String text, Mood mood, int revision)
    implements Entry {

  private static final LocalDate EARLIEST = LocalDate.of(2000, 1, 1);

  public DayNote {
    if (localDate == null || localDate.isBefore(EARLIEST)) {
      throw new InvalidGoalException("localDate");
    }
    text = Objects.requireNonNullElse(GoalText.optional("text", text, MAX_TEXT), "");
  }

  public boolean saysTheSameAs(DayNote other) {
    return text.equals(other.text) && mood == other.mood;
  }

  @Override
  public DayNote withRevision(int newRevision) {
    return new DayNote(userId, localDate, text, mood, newRevision);
  }

  @Override
  public String toString() {
    return "DayNote[oculto]";
  }
}
