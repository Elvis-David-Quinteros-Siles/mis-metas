package com.mismetas.ai.adapter.out.coach;

import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.ai.application.port.out.GoalCoachPort;
import com.mismetas.ai.domain.CoachAnswer;
import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;

/** La IA está apagada: la app ofrece sus plantillas o escribir a mano. */
class NoCoach implements GoalCoachPort {

  @Override
  public CoachAnswer suggest(Wish wish) {
    throw new CoachUnavailableException();
  }

  @Override
  public CoachAnswer improve(RoughGoal goal) {
    throw new CoachUnavailableException();
  }
}
