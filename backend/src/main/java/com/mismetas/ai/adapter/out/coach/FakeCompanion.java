package com.mismetas.ai.adapter.out.coach;

import com.mismetas.ai.application.port.out.CompanionPort;
import com.mismetas.ai.domain.ChatAnswer;
import com.mismetas.ai.domain.ChatAnswer.NeedsSupport;
import com.mismetas.ai.domain.ChatAnswer.Proposal;
import com.mismetas.ai.domain.ChatAnswer.Reply;
import com.mismetas.ai.domain.CompanionContext;
import com.mismetas.ai.domain.CompanionGoal;
import com.mismetas.ai.domain.Conversation;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.PlannedGoal;
import com.mismetas.ai.domain.WeekSummary;
import com.mismetas.goal.domain.DayPart;
import java.time.DayOfWeek;
import java.util.Comparator;
import java.util.EnumSet;
import java.util.List;
import java.util.Locale;

/** Respuestas fijas para pruebas y desarrollo: «nueva» y «cambiar» traen propuestas. */
class FakeCompanion implements CompanionPort {

  @Override
  public ChatAnswer chat(CompanionContext context, Conversation conversation) {
    var message = conversation.message().text().toLowerCase(Locale.ROOT);
    if (FakeCoach.DANGEROUS.matcher(message).find()) {
      return new NeedsSupport();
    }
    if (message.contains("nueva")) {
      return new Reply(
          "¿Qué te parece empezar con algo pequeño?",
          List.of(
              new Proposal(
                  null,
                  new GoalSuggestion(
                      "Estirar 5 minutos",
                      EnumSet.allOf(DayOfWeek.class),
                      DayPart.MORNING,
                      "Después de levantarme",
                      "Estirar 1 minuto"))));
    }
    if (message.contains("cambiar") && !context.goals().isEmpty()) {
      return new Reply(
          "Podemos hacerla más corta.",
          List.of(
              new Proposal(
                  1,
                  GoalSuggestion.improved(
                      "Practicar 10 minutos", "Después de desayunar", "Practicar 1 minuto"))));
    }
    return new Reply("Te leo. Un paso pequeño hoy ya cuenta.", List.of());
  }

  @Override
  public WeekSummary summarizeWeek(CompanionContext context) {
    var days = context.goals().stream().mapToInt(CompanionGoal::fulfilled).sum();
    return new WeekSummary(
        "Esta semana cumpliste " + days + " veces.", "Elige una meta y hazla a la misma hora.");
  }

  /** Primero las importantes. Las que no caben van al final, en su versión mínima. */
  @Override
  public List<PlannedGoal> planDay(CompanionContext context, int minutes) {
    return context.goals().stream()
        .sorted(Comparator.comparing(goal -> !goal.traits().important()))
        .map(goal -> new PlannedGoal(goal.number(), minutes < 15))
        .toList();
  }
}
