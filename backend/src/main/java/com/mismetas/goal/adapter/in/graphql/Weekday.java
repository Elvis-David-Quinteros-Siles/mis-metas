package com.mismetas.goal.adapter.in.graphql;

import java.time.DayOfWeek;
import java.util.Collection;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

/** En el mismo orden que {@link DayOfWeek}. */
enum Weekday {
  MON,
  TUE,
  WED,
  THU,
  FRI,
  SAT,
  SUN;

  static List<Weekday> of(Collection<DayOfWeek> days) {
    return days.stream().map(day -> values()[day.ordinal()]).toList();
  }

  static Set<DayOfWeek> toDomain(Collection<Weekday> days) {
    return days == null
        ? null
        : days.stream().map(day -> DayOfWeek.values()[day.ordinal()]).collect(Collectors.toSet());
  }
}
