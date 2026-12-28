package com.mismetas.ai.adapter.out.coach;

import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.ai.application.port.out.CompanionPort;
import com.mismetas.ai.domain.ChatAnswer;
import com.mismetas.ai.domain.CompanionContext;
import com.mismetas.ai.domain.Conversation;
import com.mismetas.ai.domain.PlannedGoal;
import com.mismetas.ai.domain.WeekSummary;
import java.util.List;

/** La IA está apagada: la app usa sus alternativas (RF-23.8). */
class NoCompanion implements CompanionPort {

  @Override
  public ChatAnswer chat(CompanionContext context, Conversation conversation) {
    throw new CoachUnavailableException();
  }

  @Override
  public WeekSummary summarizeWeek(CompanionContext context) {
    throw new CoachUnavailableException();
  }

  @Override
  public List<PlannedGoal> planDay(CompanionContext context, int minutes) {
    throw new CoachUnavailableException();
  }
}
