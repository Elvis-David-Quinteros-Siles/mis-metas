package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.domain.Schedule;
import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import java.time.LocalDate;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Embeddable
record ScheduleRow(
    @Column(name = "effective_from") LocalDate effectiveFrom,
    @Column(name = "days_mask") short daysMask,
    @JdbcTypeCode(SqlTypes.SMALLINT) @Column(name = "weekly_times") Integer weeklyTimes) {

  static ScheduleRow of(Schedule schedule) {
    return new ScheduleRow(
        schedule.effectiveFrom(), (short) schedule.daysMask(), schedule.weeklyTimes());
  }

  Schedule toDomain() {
    return Schedule.ofMask(effectiveFrom, daysMask, weeklyTimes);
  }
}
