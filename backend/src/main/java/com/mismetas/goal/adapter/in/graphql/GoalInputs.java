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
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.Mark;
import com.mismetas.goal.domain.Measure;
import com.mismetas.goal.domain.Ramp;
import com.mismetas.goal.domain.Rhythm;
import com.mismetas.goal.domain.SkipReason;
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
      UUID areaId,
      Integer weeklyTimes,
      Boolean quitting,
      Ramp ramp) {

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
              areaId,
              Boolean.TRUE.equals(quitting),
              ramp);
      var rhythm = new Rhythm(Weekday.toDomain(days), weeklyTimes);
      return new CreateGoalCommand(id, details, rhythm, effectiveFrom);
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
      Integer weeklyTimes,
      ArgumentValue<Boolean> quitting,
      ArgumentValue<Ramp> ramp,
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
          change(quitting),
          change(ramp),
          rhythm(),
          effectiveFrom,
          change(restartedOn),
          pause);
    }

    private Change<Rhythm> rhythm() {
      if (!days.isOmitted()) {
        return Change.to(new Rhythm(Weekday.toDomain(days.value()), weeklyTimes));
      }
      if (weeklyTimes != null) {
        throw new InvalidGoalException("weeklyTimes");
      }
      return Change.keep();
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
      UUID id,
      UUID goalId,
      LocalDate localDate,
      CheckInStatus status,
      Boolean skipped,
      SkipReason reason,
      String reasonText,
      Integer doneHour) {

    RecordCheckInCommand toCommand() {
      var mark = new Mark(status, Boolean.TRUE.equals(skipped), reason, reasonText, doneHour);
      return new RecordCheckInCommand(id, goalId, localDate, mark);
    }

    @Override
    public String toString() {
      return "[oculto]";
    }
  }

  record AmountInput(UUID id, UUID goalId, LocalDate localDate, int delta, Integer doneHour) {

    AddAmountCommand toCommand() {
      return new AddAmountCommand(id, goalId, localDate, delta, doneHour);
    }
  }

  private GoalInputs() {}
}
