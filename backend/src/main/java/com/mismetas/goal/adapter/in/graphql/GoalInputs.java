package com.mismetas.goal.adapter.in.graphql;

import com.mismetas.goal.application.port.in.AddAmountCommand;
import com.mismetas.goal.application.port.in.Change;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.RecordCheckInCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand;
import com.mismetas.goal.application.port.in.UpdateGoalCommand.Pause;
import com.mismetas.goal.domain.CheckInStatus;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.Measure;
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
      UUID photoId,
      Integer target,
      String unit,
      Integer durationMinutes,
      Boolean important,
      UUID areaId) {

    CreateGoalCommand toCommand() {
      var details =
          new GoalDetails(
              text,
              dayPart,
              cue,
              why,
              minimalVersion,
              photoId,
              new Measure(target, unit, durationMinutes),
              Boolean.TRUE.equals(important),
              areaId);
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
      ArgumentValue<Integer> target,
      ArgumentValue<String> unit,
      ArgumentValue<Integer> durationMinutes,
      ArgumentValue<Boolean> important,
      ArgumentValue<UUID> areaId,
      ArgumentValue<LocalDate> restartedOn,
      Pause pause) {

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
          change(target),
          change(unit),
          change(durationMinutes),
          change(important),
          change(areaId),
          days.isOmitted() ? Change.keep() : Change.to(Weekday.toDomain(days.value())),
          effectiveFrom,
          change(restartedOn),
          pause);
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

  record AmountInput(UUID id, UUID goalId, LocalDate localDate, int delta) {

    AddAmountCommand toCommand() {
      return new AddAmountCommand(id, goalId, localDate, delta);
    }
  }

  private GoalInputs() {}
}
