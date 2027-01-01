package com.mismetas.journal.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.Objects;
import java.util.UUID;

/** Las dos respuestas de la revisión de un mes; {@code month} es su primer día (RF-33.5). */
public record MonthReview(UUID userId, LocalDate month, String helped, String change, int revision)
    implements Entry {

  private static final LocalDate EARLIEST = LocalDate.of(2000, 1, 1);

  public MonthReview {
    if (month == null || month.getDayOfMonth() != 1 || month.isBefore(EARLIEST)) {
      throw new InvalidGoalException("month");
    }
    helped = Objects.requireNonNullElse(GoalText.optional("helped", helped, MAX_TEXT), "");
    change = Objects.requireNonNullElse(GoalText.optional("change", change, MAX_TEXT), "");
  }

  @Override
  public MonthReview withRevision(int newRevision) {
    return new MonthReview(userId, month, helped, change, newRevision);
  }

  @Override
  public String toString() {
    return "MonthReview[oculto]";
  }
}
