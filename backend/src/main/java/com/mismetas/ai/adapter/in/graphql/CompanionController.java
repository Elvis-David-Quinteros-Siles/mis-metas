package com.mismetas.ai.adapter.in.graphql;

import com.mismetas.ai.adapter.in.graphql.CoachController.CoachError;
import com.mismetas.ai.adapter.in.graphql.CoachController.Suggestion;
import com.mismetas.ai.application.port.in.CompanionReply;
import com.mismetas.ai.application.port.in.CompanionUseCase;
import com.mismetas.ai.application.port.in.CompanionUseCase.DayStep;
import com.mismetas.ai.domain.ChatMessage;
import com.mismetas.ai.domain.ChatMessage.Author;
import com.mismetas.ai.domain.Conversation;
import com.mismetas.goal.domain.InvalidGoalException;
import java.util.List;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class CompanionController {

  record ChatMessageInput(Author author, String text) {}

  record ChatProposal(UUID goalId, Suggestion suggestion) {}

  record ChatPayload(
      String reply,
      List<ChatProposal> proposals,
      int remainingToday,
      String supportMessage,
      List<CoachError> errors) {}

  record WeekSummaryPayload(
      String text, String nextStep, int remainingToday, List<CoachError> errors) {}

  record DayPlanPayload(List<DayStep> steps, int remainingToday, List<CoachError> errors) {}

  private final CompanionUseCase companion;

  CompanionController(CompanionUseCase companion) {
    this.companion = companion;
  }

  @QueryMapping
  int coachRemaining(@AuthenticationPrincipal Jwt token) {
    return companion.remainingToday(userId(token));
  }

  @MutationMapping
  ChatPayload chat(
      @AuthenticationPrincipal Jwt token,
      @Argument String message,
      @Argument List<ChatMessageInput> history) {
    try {
      var before = history.stream().map(m -> new ChatMessage(m.author(), m.text())).toList();
      var reply =
          companion.chat(
              userId(token), new Conversation(before, new ChatMessage(Author.PERSON, message)));
      var left = reply.remainingToday();
      return switch (reply.status()) {
        case ANSWERED -> {
          var proposals =
              reply.value().proposals().stream()
                  .map(p -> new ChatProposal(p.goalId(), Suggestion.of(p.suggestion())))
                  .toList();
          yield new ChatPayload(reply.value().reply(), proposals, left, null, List.of());
        }
        case NEEDS_SUPPORT ->
            new ChatPayload(null, List.of(), left, CoachController.SUPPORT, List.of());
        case LIMIT, UNAVAILABLE -> new ChatPayload(null, List.of(), left, null, errors(reply));
      };
    } catch (InvalidGoalException e) {
      return new ChatPayload(null, List.of(), coachRemaining(token), null, invalid(e));
    }
  }

  @MutationMapping
  WeekSummaryPayload summarizeWeek(@AuthenticationPrincipal Jwt token) {
    var reply = companion.summarizeWeek(userId(token));
    var summary = reply.value();
    return summary == null
        ? new WeekSummaryPayload(null, null, reply.remainingToday(), errors(reply))
        : new WeekSummaryPayload(
            summary.text(), summary.nextStep(), reply.remainingToday(), List.of());
  }

  @MutationMapping
  DayPlanPayload planDay(@AuthenticationPrincipal Jwt token, @Argument int minutes) {
    try {
      var reply = companion.planDay(userId(token), minutes);
      return reply.value() == null
          ? new DayPlanPayload(List.of(), reply.remainingToday(), errors(reply))
          : new DayPlanPayload(reply.value(), reply.remainingToday(), List.of());
    } catch (InvalidGoalException e) {
      return new DayPlanPayload(List.of(), coachRemaining(token), invalid(e));
    }
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }

  private static List<CoachError> errors(CompanionReply<?> reply) {
    return List.of(
        reply.status() == CompanionReply.Status.LIMIT
            ? CoachController.LIMIT
            : CoachController.UNAVAILABLE);
  }

  private static List<CoachError> invalid(InvalidGoalException e) {
    return List.of(CoachController.invalid(e));
  }
}
