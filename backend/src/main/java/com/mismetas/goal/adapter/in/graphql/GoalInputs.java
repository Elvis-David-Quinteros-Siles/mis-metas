package com.mismetas.goal.adapter.in.graphql;

import com.mismetas.goal.application.port.in.Change;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.GoalDetails;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.graphql.data.ArgumentValue;

/** Entradas del esquema. No muestran su contenido, para que no llegue a los registros. */
final class GoalInputs {

  record CreateGoalInput(
      UUID id,
      String text,
      List<Weekday> days,
      LocalDate effectiveFrom,
      DayPart dayPart,
      String cue,
      String why,
      String minimalVersion,
      UUID photoId) {

    CreateGoalCommand toCommand() {
      var details = new GoalDetails(text, dayPart, cue, why, minimalVersion, photoId);
      return new CreateGoalCommand(id, details, Weekday.toDomain(days), effectiveFrom);
    }

    @Override
    public String toString() {
      return "CreateGoalInput[oculto]";
    }
  }

  record UpdateGoalInput(
      UUID id,
      int baseRevision,
      ArgumentValue<String> text,
      ArgumentValue<List<Weekday>> days,
      LocalDate effectiveFrom,
      ArgumentValue<DayPart> dayPart,
      ArgumentValue<String> cue,
      ArgumentValue<String> why,
      ArgumentValue<String> minimalVersion,
      ArgumentValue<UUID> photoId,
      ArgumentValue<LocalDate> restartedOn) {

    UpdateGoalCommand toCommand() {
      return new UpdateGoalCommand(
          id,
          baseRevision,
          change(text),
          change(dayPart),
          change(cue),
          change(why),
          change(minimalVersion),
          change(photoId),
          days.isOmitted() ? Change.keep() : Change.to(Weekday.toDomain(days.value())),
          effectiveFrom,
          change(restartedOn));
    }

    private static <T> Change<T> change(ArgumentValue<T> argument) {
      return argument.isOmitted() ? Change.keep() : Change.to(argument.value());
    }

    @Override
    public String toString() {
      return "UpdateGoalInput[oculto]";
    }
  }

  record CheckInInput(
      UUID id, UUID goalId, LocalDate localDate, CheckInStatus status, Boolean skipped) {

    RecordCheckInCommand toCommand() {
      return new RecordCheckInCommand(id, goalId, localDate, status, Boolean.TRUE.equals(skipped));
    }
  }

  private GoalInputs() {}
}
