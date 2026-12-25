package com.mismetas.goal.adapter.out.persistence;

import com.mismetas.goal.domain.Schedule;
import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import java.time.LocalDate;

@Embeddable
record ScheduleRow(
    @Column(name = "effective_from") LocalDate effectiveFrom,
    @Column(name = "days_mask") short daysMask) {

  static ScheduleRow of(Schedule schedule) {
    return new ScheduleRow(schedule.effectiveFrom(), (short) schedule.daysMask());
  }

  Schedule toDomain() {
    return Schedule.ofMask(effectiveFrom, daysMask);
  }
}
