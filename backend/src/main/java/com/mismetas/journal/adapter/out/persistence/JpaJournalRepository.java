package com.mismetas.journal.adapter.out.persistence;

import com.mismetas.journal.application.port.out.JournalRepositoryPort;
import com.mismetas.journal.domain.DayNote;
import com.mismetas.journal.domain.Entry;
import com.mismetas.journal.domain.MonthReview;
import jakarta.persistence.EntityManager;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
class JpaJournalRepository implements JournalRepositoryPort {

  private final EntityManager entities;

  JpaJournalRepository(EntityManager entities) {
    this.entities = entities;
  }

  @Override
  public Optional<DayNote> findNote(UUID userId, LocalDate date) {
    return Optional.ofNullable(
            entities.find(DayNoteEntity.class, new DayNoteEntity.Key(userId, date)))
        .map(DayNoteEntity::toDomain);
  }

  @Override
  public Optional<MonthReview> findReview(UUID userId, LocalDate month) {
    return Optional.ofNullable(
            entities.find(MonthReviewEntity.class, new MonthReviewEntity.Key(userId, month)))
        .map(MonthReviewEntity::toDomain);
  }

  @Override
  public List<DayNote> notesSince(UUID userId, int revision, int limit) {
    return since(DayNoteEntity.class, userId, revision, limit).stream()
        .map(DayNoteEntity::toDomain)
        .toList();
  }

  @Override
  public List<MonthReview> reviewsSince(UUID userId, int revision, int limit) {
    return since(MonthReviewEntity.class, userId, revision, limit).stream()
        .map(MonthReviewEntity::toDomain)
        .toList();
  }

  @Override
  public void save(Entry entry) {
    entities.merge(
        switch (entry) {
          case DayNote note -> new DayNoteEntity(note);
          case MonthReview review -> new MonthReviewEntity(review);
        });
  }

  private <E> List<E> since(Class<E> type, UUID userId, int revision, int limit) {
    return entities
        .createQuery(
            "from %s where userId = :user and revision > :revision order by revision"
                .formatted(type.getSimpleName()),
            type)
        .setParameter("user", userId)
        .setParameter("revision", revision)
        .setMaxResults(limit)
        .getResultList();
  }
}
