package com.mismetas.journal.adapter.in.graphql;

import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.journal.application.port.in.JournalUseCase;
import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Letter;
import com.mismetas.journal.domain.MonthReview;
import com.mismetas.journal.domain.Mood;
import com.mismetas.journal.domain.Win;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Supplier;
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

    static final JournalError LETTER_CONFLICT =
        new JournalError("CONFLICT", "Una carta escrita no cambia", null);

    static final JournalError LETTER_NOT_FOUND =
        new JournalError("NOT_FOUND", "No encontramos esa carta", null);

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

  record WriteLetterInput(UUID id, String text, LocalDate writtenOn, LocalDate openOn) {

    @Override
    public String toString() {
      return "[oculto]";
    }
  }

  record WinInput(UUID id, String text, LocalDate date, boolean removed) {

    @Override
    public String toString() {
      return "[oculto]";
    }
  }

  record LetterPayload(Letter letter, List<JournalError> errors) {}

  record WinPayload(Win win, List<JournalError> errors) {}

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

  @MutationMapping
  LetterPayload writeLetter(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument WriteLetterInput input) {
    try {
      var letter =
          Letter.closed(input.id(), userId(token), input.text(), input.writtenOn(), input.openOn());
      var result = journal.writeLetter(operationId, letter);
      return new LetterPayload(
          result.letter(), result.isConflict() ? List.of(JournalError.LETTER_CONFLICT) : List.of());
    } catch (InvalidGoalException e) {
      return new LetterPayload(null, List.of(JournalError.of(e)));
    }
  }

  @MutationMapping
  LetterPayload openLetter(
      @AuthenticationPrincipal Jwt token,
      @Argument UUID operationId,
      @Argument UUID id,
      @Argument LocalDate openedOn) {
    return letter(() -> journal.openLetter(userId(token), operationId, id, openedOn));
  }

  @MutationMapping
  LetterPayload removeLetter(
      @AuthenticationPrincipal Jwt token, @Argument UUID operationId, @Argument UUID id) {
    return letter(() -> journal.removeLetter(userId(token), operationId, id));
  }

  @MutationMapping
  WinPayload saveWin(
      @AuthenticationPrincipal Jwt token, @Argument UUID operationId, @Argument WinInput input) {
    try {
      var win = new Win(input.id(), userId(token), input.text(), input.date(), input.removed(), 0);
      return new WinPayload(journal.saveWin(operationId, win), List.of());
    } catch (InvalidGoalException e) {
      return new WinPayload(null, List.of(JournalError.of(e)));
    }
  }

  private static LetterPayload letter(Supplier<Optional<Letter>> change) {
    try {
      return change
          .get()
          .map(letter -> new LetterPayload(letter, List.of()))
          .orElseGet(() -> new LetterPayload(null, List.of(JournalError.LETTER_NOT_FOUND)));
    } catch (InvalidGoalException e) {
      return new LetterPayload(null, List.of(JournalError.of(e)));
    }
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }
}
