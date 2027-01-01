package com.mismetas.journal.adapter.out.persistence;

import com.mismetas.journal.domain.MonthReview;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.IdClass;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "month_reviews")
@IdClass(MonthReviewEntity.Key.class)
class MonthReviewEntity {

  record Key(UUID userId, LocalDate month) {}

  @Id
  @Column(name = "user_id")
  private UUID userId;

  @Id private LocalDate month;

  private String helped;

  private String change;

  private int revision;

  protected MonthReviewEntity() {}

  MonthReviewEntity(MonthReview review) {
    userId = review.userId();
    month = review.month();
    helped = review.helped();
    change = review.change();
    revision = review.revision();
  }

  MonthReview toDomain() {
    return new MonthReview(userId, month, helped, change, revision);
  }
}
