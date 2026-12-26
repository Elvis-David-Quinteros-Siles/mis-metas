package com.mismetas.ai.adapter.out.coach;

import com.mismetas.ai.application.port.out.GoalCoachPort;
import com.mismetas.ai.domain.CoachAnswer;
import com.mismetas.ai.domain.CoachAnswer.NeedsSupport;
import com.mismetas.ai.domain.CoachAnswer.Proposals;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;
import com.mismetas.goal.domain.DayPart;
import java.time.DayOfWeek;
import java.util.EnumSet;
import java.util.List;
import java.util.regex.Pattern;

/** Respuestas fijas para pruebas y desarrollo. No entiende lo que se le escribe. */
class FakeCoach implements GoalCoachPort {

  private static final Pattern DANGEROUS =
      Pattern.compile("hacerme daño|dejar de comer", Pattern.CASE_INSENSITIVE);

  @Override
  public CoachAnswer suggest(Wish wish) {
    if (DANGEROUS.matcher(wish.text()).find()) {
      return new NeedsSupport();
    }
    return new Proposals(
        List.of(
            new GoalSuggestion(
                "Practicar 10 minutos",
                EnumSet.allOf(DayOfWeek.class),
                wish.availableAt(),
                "Después de cenar",
                "Practicar 1 minuto"),
            new GoalSuggestion(
                "Anotar un avance",
                EnumSet.of(DayOfWeek.MONDAY, DayOfWeek.WEDNESDAY, DayOfWeek.FRIDAY),
                DayPart.NIGHT,
                "Al cepillarme los dientes",
                "Escribir una palabra")));
  }

  @Override
  public CoachAnswer improve(RoughGoal goal) {
    if (DANGEROUS.matcher(goal.text()).find()) {
      return new NeedsSupport();
    }
    return new Proposals(
        List.of(
            GoalSuggestion.improved(
                "Practicar 10 minutos", "Después de desayunar", "Practicar 1 minuto")));
  }
}
