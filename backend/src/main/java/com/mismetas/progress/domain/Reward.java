package com.mismetas.progress.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.time.LocalDate;
import java.util.Set;
import java.util.UUID;

/**
 * Lo que la persona se regala al llegar a un logro o al terminar un reto (RF-18.5). Quitarlo borra
 * el texto y conserva la fila, para que los otros teléfonos se enteren.
 */
public record Reward(
    UUID id,
    UUID goalId,
    UUID userId,
    Integer milestone,
    UUID challengeId,
    String text,
    LocalDate enjoyedOn,
    boolean removed,
    int revision) {

  private static final Set<Integer> MILESTONES = Set.of(7, 30, 100);

  public Reward {
    if ((milestone == null) == (challengeId == null)
        || (milestone != null && !MILESTONES.contains(milestone))) {
      throw new InvalidGoalException("milestone");
    }
    text = removed ? "" : GoalText.required("text", text, GoalText.SHORT);
    enjoyedOn = removed ? null : enjoyedOn;
  }

  public Reward withId(UUID newId) {
    return new Reward(
        newId, goalId, userId, milestone, challengeId, text, enjoyedOn, removed, revision);
  }

  public Reward withRevision(int newRevision) {
    return new Reward(
        id, goalId, userId, milestone, challengeId, text, enjoyedOn, removed, newRevision);
  }

  @Override
  public String toString() {
    return "Reward[oculto]";
  }
}
