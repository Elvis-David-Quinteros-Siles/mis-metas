package com.mismetas.journal.application.port.out;

import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Entry;
import com.mismetas.journal.domain.Letter;
import com.mismetas.journal.domain.MonthReview;
import com.mismetas.journal.domain.Win;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/** Las listas de cambios van en orden de revisión. */
public interface JournalRepositoryPort {

  Optional<DayNote> findNote(UUID userId, LocalDate date);

  Optional<MonthReview> findReview(UUID userId, LocalDate month);

  Optional<Letter> findLetter(UUID userId, UUID id);

  Optional<Win> findWin(UUID userId, UUID id);

  List<DayNote> notesSince(UUID userId, int revision, int limit);

  List<MonthReview> reviewsSince(UUID userId, int revision, int limit);

  List<Letter> lettersSince(UUID userId, int revision, int limit);

  List<Win> winsSince(UUID userId, int revision, int limit);

  void save(Entry entry);
}
