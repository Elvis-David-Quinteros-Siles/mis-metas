package com.mismetas.ai.application.port.out;

import com.mismetas.ai.domain.ChatAnswer;
import com.mismetas.ai.domain.CompanionContext;
import com.mismetas.ai.domain.Conversation;
import com.mismetas.ai.domain.PlannedGoal;
import com.mismetas.ai.domain.WeekSummary;
import java.util.List;

/**
 * Quien acompaña a la persona con sus metas a la vista. Aparte de {@link GoalCoachPort} porque
 * recibe datos de las metas: solo {@link CompanionContext}. Lanza {@link CoachUnavailableException}
 * si no puede ayudar ahora.
 */
public interface CompanionPort {

  ChatAnswer chat(CompanionContext context, Conversation conversation);

  WeekSummary summarizeWeek(CompanionContext context);

  /** Puede faltar o sobrar alguna meta: quien llama lo revisa. */
  List<PlannedGoal> planDay(CompanionContext context, int minutes);
}
