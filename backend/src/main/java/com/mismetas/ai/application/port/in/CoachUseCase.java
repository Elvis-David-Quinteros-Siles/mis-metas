package com.mismetas.ai.application.port.in;

import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;
import java.util.UUID;

/** Pide propuestas a la IA. No guarda ninguna meta: eso lo decide la persona (RF-09.3). */
public interface CoachUseCase {

  CoachReply suggest(UUID userId, Wish wish);

  CoachReply improve(UUID userId, RoughGoal goal);

  int remainingToday(UUID userId);
}
