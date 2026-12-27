package com.mismetas.goal.domain;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Resultado de una meta en una fecha local. {@code skipped} es «Hoy no puedo» y solo acompaña a
 * {@code NONE}: así lo entiende también la app 8 (S-73). {@code target} es la cantidad que tenía la
 * meta ese día, o nulo si no tenía (RF-20.6).
 */
public record CheckIn(
    UUID id,
    UUID goalId,
    UUID userId,
    LocalDate localDate,
    CheckInStatus status,
    boolean skipped,
    int amount,
    Integer target,
    int revision) {

  public CheckIn {
    if (skipped && status != CheckInStatus.NONE) {
      throw new InvalidGoalException("skipped");
    }
  }

  /** Un día sin marcar todavía. */
  public static CheckIn empty(UUID id, Goal goal, LocalDate date, LocalDate latest) {
    if (date == null || date.isBefore(goal.createdOn()) || date.isAfter(latest)) {
      throw new InvalidGoalException("localDate");
    }
    return new CheckIn(id, goal.id(), goal.userId(), date, CheckInStatus.NONE, false, 0, null, 0);
  }

  /**
   * Completar deja la cantidad del día y desmarcar la vacía. La versión mínima, «Hoy no puedo» y su
   * «Deshacer» conservan lo sumado (S-68, S-95).
   */
  public CheckIn marked(CheckInStatus newStatus, boolean newSkipped, Integer dayTarget) {
    var newAmount =
        switch (newStatus) {
          case DONE -> dayTarget == null ? amount : Math.max(amount, dayTarget);
          case MINIMAL -> amount;
          case NONE -> newSkipped || skipped ? amount : 0;
        };
    return with(newStatus, newSkipped, newAmount, dayTarget);
  }

  /** {@code delta} puede ser negativo. Al llegar a la cantidad, el día queda cumplido (RF-20.2). */
  public CheckIn adding(int delta, Integer dayTarget) {
    if (dayTarget == null) {
      throw new InvalidGoalException("goalId");
    }
    if (delta == 0 || Math.abs(delta) > Measure.MAX_AMOUNT) {
      throw new InvalidGoalException("delta");
    }
    var total = Math.clamp(amount + delta, 0, Measure.MAX_AMOUNT);
    var minimal = status == CheckInStatus.MINIMAL ? CheckInStatus.MINIMAL : CheckInStatus.NONE;
    return with(total >= dayTarget ? CheckInStatus.DONE : minimal, false, total, dayTarget);
  }

  public CheckIn withRevision(int newRevision) {
    return new CheckIn(id, goalId, userId, localDate, status, skipped, amount, target, newRevision);
  }

  private CheckIn with(
      CheckInStatus newStatus, boolean newSkipped, int newAmount, Integer newTarget) {
    return new CheckIn(
        id, goalId, userId, localDate, newStatus, newSkipped, newAmount, newTarget, revision);
  }
}
