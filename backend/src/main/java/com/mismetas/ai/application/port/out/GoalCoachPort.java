package com.mismetas.ai.application.port.out;

import com.mismetas.ai.domain.CoachAnswer;
import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;

/** Quien propone metas. Lanza {@link CoachUnavailableException} si no puede ayudar ahora. */
public interface GoalCoachPort {

  CoachAnswer suggest(Wish wish);

  /** Si propone algo, es una sola meta. */
  CoachAnswer improve(RoughGoal goal);
}
