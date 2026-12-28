package com.mismetas.ai.application.port.in;

import com.mismetas.ai.domain.Conversation;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.WeekSummary;
import java.util.List;
import java.util.UUID;

/**
 * La IA que acompaña (RF-23). No guarda nada: ni la conversación ni lo que propone. Cada pregunta
 * usa una consulta del límite diario, el mismo de {@link CoachUseCase}.
 */
public interface CompanionUseCase {

  record Chat(String reply, List<ProposedGoal> proposals) {}

  /** {@code goalId} es nulo si la meta es nueva. */
  record ProposedGoal(UUID goalId, GoalSuggestion suggestion) {}

  record DayStep(UUID goalId, boolean useMinimal) {}

  CompanionReply<Chat> chat(UUID userId, Conversation conversation);

  /** Sin metas no hay nada que resumir: no se consulta a la IA. */
  CompanionReply<WeekSummary> summarizeWeek(UUID userId);

  /** Todas las metas que faltan hoy, una vez cada una. Sin ninguna, no se consulta a la IA. */
  CompanionReply<List<DayStep>> planDay(UUID userId, int minutes);

  int remainingToday(UUID userId);
}
