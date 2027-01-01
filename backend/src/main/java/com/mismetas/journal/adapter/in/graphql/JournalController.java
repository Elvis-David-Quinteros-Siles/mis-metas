package com.mismetas.journal.adapter.in.graphql;

import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.journal.application.port.in.JournalUseCase;
import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.MonthReview;
import com.mismetas.journal.domain.Mood;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class JournalController {

  record JournalError(String code, String message, String field) {

    static final JournalError CONFLICT =
        new JournalError("CONFLICT", "La nota cambió en otro teléfono", null);

    static JournalError of(InvalidGoalException e) {
      return new JournalError("VALIDATION", "Revisa este dato", e.field());
    }
  }

  record DayNoteInput(LocalDate localDate, String text, Mood mood, int baseRevision) {

    @Override
    public String toString() {
      return "[oculto]";
    }
  }

  record MonthReviewInput(LocalDate month, String helped, String change) {

    @Override
    public String toString() {
      return "[oculto]";
    }
  }

  record DayNotePayload(DayNote note, List<JournalError> errors) {}

  record MonthReviewPayload(MonthReview review, List<JournalError> errors) {}

  private final JournalUseCase journal;

  JournalController(JournalUseCase journal) {
    this.journal = journal;
  }

  @MutationMapping
  DayNotePayload saveDayNote(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument DayNoteInput input) {
    try {
      var note = new DayNote(userId(token), input.localDate(), input.text(), input.mood(), 0);
      var result = journal.saveNote(operationId, note, input.baseRevision());
      return new DayNotePayload(
          result.note(), result.isConflict() ? List.of(JournalError.CONFLICT) : List.of());
    } catch (InvalidGoalException e) {
      return new DayNotePayload(null, List.of(JournalError.of(e)));
    }
  }

  @MutationMapping
  MonthReviewPayload saveMonthReview(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument MonthReviewInput input) {
    try {
      var review = new MonthReview(userId(token), input.month(), input.helped(), input.change(), 0);
      return new MonthReviewPayload(journal.saveReview(operationId, review), List.of());
    } catch (InvalidGoalException e) {
      return new MonthReviewPayload(null, List.of(JournalError.of(e)));
    }
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }
}
