package com.mismetas.ai.adapter.in.graphql;

import com.mismetas.ai.application.port.in.CoachReply;
import com.mismetas.ai.application.port.in.CoachUseCase;
import com.mismetas.ai.domain.GoalSuggestion;
import com.mismetas.ai.domain.RoughGoal;
import com.mismetas.ai.domain.Wish;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.InvalidGoalException;
import java.util.List;
import java.util.UUID;
import java.util.function.Function;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class CoachController {

  record SuggestGoalsInput(String wish, String why, DayPart availableAt) {}

  record ImproveGoalInput(String text, String why) {}

  record SuggestionPayload(
      List<Suggestion> suggestions,
      int remainingToday,
      List<CoachError> errors,
      String supportMessage) {}

  record Suggestion(
      String text, List<String> days, DayPart dayPart, String cue, String minimalVersion) {

    static Suggestion of(GoalSuggestion goal) {
      // En el contrato, los días son las tres primeras letras en inglés.
      var days = goal.days().stream().sorted().map(day -> day.name().substring(0, 3)).toList();
      return new Suggestion(goal.text(), days, goal.dayPart(), goal.cue(), goal.minimalVersion());
    }
  }

  record CoachError(String code, String message, String field) {}

  /** Texto fijo: en algo así no se confía en lo que redacte la IA (RF-09.5). */
  static final String SUPPORT =
      "Gracias por contarlo. Esto es importante y no tienes que llevarlo a solas."
          + " Habla hoy con alguien de confianza o con un profesional de la salud."
          + " Si estás en peligro ahora, llama a emergencias.";

  static final CoachError LIMIT = new CoachError("AI_LIMIT", "Ya usaste las ayudas de hoy", null);
  static final CoachError UNAVAILABLE =
      new CoachError("AI_UNAVAILABLE", "No pude ayudarte ahora", null);

  private final CoachUseCase coach;

  CoachController(CoachUseCase coach) {
    this.coach = coach;
  }

  @MutationMapping
  SuggestionPayload suggestGoals(
      @AuthenticationPrincipal Jwt token, @Argument SuggestGoalsInput input) {
    return answer(
        token,
        userId -> coach.suggest(userId, new Wish(input.wish(), input.why(), input.availableAt())));
  }

  @MutationMapping
  SuggestionPayload improveGoal(
      @AuthenticationPrincipal Jwt token, @Argument ImproveGoalInput input) {
    return answer(token, userId -> coach.improve(userId, new RoughGoal(input.text(), input.why())));
  }

  private SuggestionPayload answer(Jwt token, Function<UUID, CoachReply> question) {
    var userId = UUID.fromString(token.getSubject());
    try {
      var reply = question.apply(userId);
      var left = reply.remainingToday();
      return switch (reply.status()) {
        case PROPOSED ->
            new SuggestionPayload(
                reply.suggestions().stream().map(Suggestion::of).toList(), left, List.of(), null);
        case NEEDS_SUPPORT -> new SuggestionPayload(List.of(), left, List.of(), SUPPORT);
        case LIMIT -> failed(LIMIT, left);
        case UNAVAILABLE -> failed(UNAVAILABLE, left);
      };
    } catch (InvalidGoalException e) {
      return failed(invalid(e), coach.remainingToday(userId));
    }
  }

  static CoachError invalid(InvalidGoalException e) {
    return new CoachError("VALIDATION", "Revisa este dato", e.field());
  }

  private static SuggestionPayload failed(CoachError error, int left) {
    return new SuggestionPayload(List.of(), left, List.of(error), null);
  }
}
