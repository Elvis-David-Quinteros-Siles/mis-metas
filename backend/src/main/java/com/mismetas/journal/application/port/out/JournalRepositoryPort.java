package com.mismetas.journal.application.port.out;

import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Entry;
import com.mismetas.journal.domain.MonthReview;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Las listas de cambios van en orden de revisión. */
public interface JournalRepositoryPort {

  Optional<DayNote> findNote(UUID userId, LocalDate date);

  Optional<MonthReview> findReview(UUID userId, LocalDate month);

  List<DayNote> notesSince(UUID userId, int revision, int limit);

  List<MonthReview> reviewsSince(UUID userId, int revision, int limit);

  void save(Entry entry);
}
