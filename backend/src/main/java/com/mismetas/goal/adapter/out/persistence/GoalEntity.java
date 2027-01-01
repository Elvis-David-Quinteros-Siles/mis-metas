package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.application.port.in.PurgeGoalsUseCase.ExpiredGoal;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.Measure;
import com.mismetas.goal.domain.Ramp;
import com.mismetas.goal.domain.Schedule;
import jakarta.persistence.CollectionTable;
import jakarta.persistence.Column;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Comparator;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import org.hibernate.annotations.BatchSize;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "goals")
class GoalEntity {

  @Id private UUID id;

  @Column(name = "user_id")
  private UUID userId;

  private String text;

  @Enumerated(EnumType.STRING)
  @JdbcTypeCode(SqlTypes.VARCHAR)
  @Column(name = "day_part")
  private DayPart dayPart;

  private String cue;
  private String why;

  @Column(name = "minimal_version")
  private String minimalVersion;

  @Column(name = "photo_id")
  private UUID photoId;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  private Integer target;

  private String unit;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  @Column(name = "duration_minutes")
  private Integer durationMinutes;

  private boolean important;

  @Column(name = "area_id")
  private UUID areaId;

  private boolean quitting;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  @Column(name = "ramp_to")
  private Integer rampTo;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  @Column(name = "ramp_by")
  private Integer rampBy;

  @Column(name = "ramp_since")
  private LocalDate rampSince;

  @Column(name = "created_on")
  private LocalDate createdOn;

  @Column(name = "deleted_at")
  private Instant deletedAt;

  @Column(name = "restarted_on")
  private LocalDate restartedOn;

  private int revision;

  @ElementCollection
  @BatchSize(size = 500)
  @CollectionTable(name = "goal_schedules", joinColumns = @JoinColumn(name = "goal_id"))
  private Set<ScheduleRow> schedules = new HashSet<>();

  protected GoalEntity() {}

  GoalEntity(Goal goal) {
    var details = goal.details();
    id = goal.id();
    userId = goal.userId();
    text = details.text();
    dayPart = details.dayPart();
    cue = details.cue();
    why = details.why();
    minimalVersion = details.minimalVersion();
    photoId = details.photoId();
    target = details.measure().target();
    unit = details.measure().unit();
    durationMinutes = details.measure().durationMinutes();
    important = details.important();
    areaId = details.areaId();
    quitting = details.quitting();
    if (details.ramp() != null) {
      rampTo = details.ramp().to();
      rampBy = details.ramp().by();
      rampSince = details.ramp().since();
    }
    createdOn = goal.createdOn();
    deletedAt = goal.deletedAt();
    restartedOn = goal.restartedOn();
    revision = goal.revision();
    schedules = goal.schedules().stream().map(ScheduleRow::of).collect(Collectors.toSet());
  }

  ExpiredGoal toExpired() {
    return new ExpiredGoal(userId, id);
  }

  /** La imagen anterior del servidor puede haber cambiado la cantidad sin saber de la subida. */
  private Ramp rampFor(Measure measure) {
    var ramp = rampTo == null ? null : new Ramp(rampTo, rampBy, rampSince);
    return ramp != null && ramp.fits(measure) ? ramp : null;
  }

  Goal toDomain() {
    var measure = new Measure(target, unit, durationMinutes);
    var details =
        new GoalDetails(
            text,
            dayPart,
            cue,
            why,
            minimalVersion,
            photoId,
            measure,
            important,
            areaId,
            quitting,
            rampFor(measure));
    var ordered =
        schedules.stream()
            .map(ScheduleRow::toDomain)
            .sorted(Comparator.comparing(Schedule::effectiveFrom))
            .toList();
    return new Goal(id, userId, details, ordered, createdOn, deletedAt, restartedOn, revision);
  }
}
