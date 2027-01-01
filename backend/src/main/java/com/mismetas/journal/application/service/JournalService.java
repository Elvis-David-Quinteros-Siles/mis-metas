package com.mismetas.journal.application.service;

import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.journal.application.port.in.JournalUseCase;
import com.mismetas.journal.application.port.out.JournalRepositoryPort;
import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Entry;
import com.mismetas.journal.domain.MonthReview;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.SyncLogPort;
import com.mismetas.shared.application.port.out.SyncLogPort.AppliedOperation;
import com.mismetas.shared.application.port.out.SyncLogPort.EntityType;
import java.time.LocalDate;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class JournalService implements JournalUseCase {

  private final JournalRepositoryPort journal;
  private final SyncLogPort log;
  private final ClockPort clock;

  public JournalService(JournalRepositoryPort journal, SyncLogPort log, ClockPort clock) {
    this.journal = journal;
    this.log = log;
    this.clock = clock;
  }

  @Override
  @Transactional
  public NoteResult saveNote(UUID operationId, DayNote note, int baseRevision) {
    requirePast("localDate", note.localDate());
    log.lock(note.userId());
    var operation = new AppliedOperation(EntityType.DAY_NOTE, null, note.localDate());
    var current = journal.findNote(note.userId(), note.localDate());
    if (wasApplied(note.userId(), operationId, operation)
        || current.filter(note::saysTheSameAs).isPresent()) {
      return new NoteResult(current.orElseThrow(), false);
    }
    if (current.filter(c -> c.revision() != baseRevision).isPresent()) {
      return new NoteResult(current.get(), true);
    }
    return new NoteResult((DayNote) apply(operationId, operation, note), false);
  }

  @Override
  @Transactional
  public MonthReview saveReview(UUID operationId, MonthReview review) {
    requirePast("month", review.month());
    log.lock(review.userId());
    var operation = new AppliedOperation(EntityType.MONTH_REVIEW, null, review.month());
    return wasApplied(review.userId(), operationId, operation)
        ? journal.findReview(review.userId(), review.month()).orElseThrow()
        : (MonthReview) apply(operationId, operation, review);
  }

  /** Un {@code operationId} no puede servir para dos cambios distintos. */
  private boolean wasApplied(UUID userId, UUID operationId, AppliedOperation operation) {
    var applied = log.findApplied(userId, operationId);
    if (applied.isPresent() && !applied.get().equals(operation)) {
      throw new InvalidGoalException("operationId");
    }
    return applied.isPresent();
  }

  private Entry apply(UUID operationId, AppliedOperation operation, Entry wanted) {
    var saved =
        wanted.withRevision(log.apply(wanted.userId(), operationId, operation, clock.now()));
    journal.save(saved);
    return saved;
  }

  private void requirePast(String field, LocalDate date) {
    if (date.isAfter(clock.latestDate())) {
      throw new InvalidGoalException(field);
    }
  }
}
