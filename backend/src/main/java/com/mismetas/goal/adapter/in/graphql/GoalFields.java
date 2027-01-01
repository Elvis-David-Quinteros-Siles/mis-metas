package com.mismetas.goal.adapter.in.graphql;

import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.Goal;
import com.mismetas.goal.domain.Ramp;
import com.mismetas.goal.domain.Schedule;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.SchemaMapping;
import org.springframework.stereotype.Controller;

/** Campos del esquema que no se llaman igual en el dominio. También los usa {@code changes}. */
@Controller
class GoalFields {

  @SchemaMapping
  DayPart dayPart(Goal goal) {
    return goal.details().dayPart();
  }

  @SchemaMapping
  String cue(Goal goal) {
    return goal.details().cue();
  }

  @SchemaMapping
  String why(Goal goal) {
    return goal.details().why();
  }

  @SchemaMapping
  String minimalVersion(Goal goal) {
    return goal.details().minimalVersion();
  }

  @SchemaMapping
  UUID photoId(Goal goal) {
    return goal.details().photoId();
  }

  @SchemaMapping
  Integer target(Goal goal) {
    return goal.details().measure().target();
  }

  @SchemaMapping
  String unit(Goal goal) {
    return goal.details().measure().unit();
  }

  @SchemaMapping
  Integer durationMinutes(Goal goal) {
    return goal.details().measure().durationMinutes();
  }

  @SchemaMapping
  boolean important(Goal goal) {
    return goal.details().important();
  }

  @SchemaMapping
  UUID areaId(Goal goal) {
    return goal.details().areaId();
  }

  @SchemaMapping
  boolean quitting(Goal goal) {
    return goal.details().quitting();
  }

  @SchemaMapping
  Ramp ramp(Goal goal) {
    return goal.details().ramp();
  }

  @SchemaMapping
  OffsetDateTime deletedAt(Goal goal) {
    return goal.deletedAt() == null ? null : goal.deletedAt().atOffset(ZoneOffset.UTC);
  }

  @SchemaMapping
  List<Weekday> days(Schedule schedule) {
    return Weekday.of(schedule.days());
  }
}
