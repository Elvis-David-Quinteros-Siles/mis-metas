package com.mismetas.goal.domain;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Resultado de una meta en una fecha local. {@code skipped} es «Hoy no puedo» y solo acompaña a
 * {@code NONE}: así lo entiende también la app 8 (S-73). {@code target} es la cantidad que tenía la
 * meta ese día, o nulo si no tenía (RF-20.6).
 *
 * <p>{@code reason} solo vale con {@code skipped}, {@code reasonText} solo con {@code OTHER} y
 * {@code doneHour} solo si está cumplido. Una imagen anterior del servidor puede haberlos dejado en
 * la base: aquí se ignoran.
 */
public record CheckIn(
    UUID id,
    UUID goalId,
    UUID userId,
    LocalDate localDate,
    CheckInStatus status,
    boolean skipped,
    SkipReason reason,
    String reasonText,
    Integer doneHour,
    int amount,
    Integer target,
    int revision) {

  public CheckIn {
    if (skipped && status != CheckInStatus.NONE) {
      throw new InvalidGoalException("skipped");
    }
    reason = skipped ? reason : null;
    reasonText = reason == SkipReason.OTHER ? reasonText : null;
    doneHour = status == CheckInStatus.NONE ? null : doneHour;
  }

  /** Un día sin marcar todavía. */
  public static CheckIn empty(UUID id, Goal goal, LocalDate date, LocalDate latest) {
    if (date == null || date.isBefore(goal.createdOn()) || date.isAfter(latest)) {
      throw new InvalidGoalException("localDate");
    }
    return new CheckIn(
        id,
        goal.id(),
        goal.userId(),
        date,
        CheckInStatus.NONE,
        false,
        null,
        null,
        null,
        0,
        null,
        0);
  }

  /**
   * Completar deja la cantidad del día y desmarcar la vacía. La versión mínima, «Hoy no puedo» y su
   * «Deshacer» conservan lo sumado (S-68, S-95).
   */
  public CheckIn marked(Mark mark, Integer dayTarget) {
    var newAmount =
        switch (mark.status()) {
          case DONE -> dayTarget == null ? amount : Math.max(amount, dayTarget);
          case MINIMAL -> amount;
          case NONE -> mark.skipped() || skipped ? amount : 0;
        };
    // Una app anterior repite «Hoy no puedo» sin conocer el motivo: no lo quita.
    var keepsReason = mark.reason() == null;
    return new CheckIn(
        id,
        goalId,
        userId,
        localDate,
        mark.status(),
        mark.skipped(),
        keepsReason ? reason : mark.reason(),
        keepsReason ? reasonText : mark.reasonText(),
        firstHour(mark.doneHour()),
        newAmount,
        dayTarget,
        revision);
  }

  /** {@code delta} puede ser negativo. Al llegar a la cantidad, el día queda cumplido (RF-20.2). */
  public CheckIn adding(int delta, Integer hour, Integer dayTarget) {
    if (dayTarget == null) {
      throw new InvalidGoalException("goalId");
    }
    if (delta == 0 || Math.abs(delta) > Measure.MAX_AMOUNT) {
      throw new InvalidGoalException("delta");
    }
    Mark.requireHour(hour);
    var total = Math.clamp(amount + delta, 0, Measure.MAX_AMOUNT);
    var minimal = status == CheckInStatus.MINIMAL ? CheckInStatus.MINIMAL : CheckInStatus.NONE;
    return new CheckIn(
        id,
        goalId,
        userId,
        localDate,
        total >= dayTarget ? CheckInStatus.DONE : minimal,
        false,
        null,
        null,
        firstHour(hour),
        total,
        dayTarget,
        revision);
  }

  public CheckIn withRevision(int newRevision) {
    return new CheckIn(
        id,
        goalId,
        userId,
        localDate,
        status,
        skipped,
        reason,
        reasonText,
        doneHour,
        amount,
        target,
        newRevision);
  }

  /** La hora es la de la primera vez que el día quedó cumplido; desmarcarlo la borra. */
  private Integer firstHour(Integer hour) {
    return doneHour == null ? hour : doneHour;
  }

  @Override
  public String toString() {
    return "CheckIn[oculto]";
  }
}
