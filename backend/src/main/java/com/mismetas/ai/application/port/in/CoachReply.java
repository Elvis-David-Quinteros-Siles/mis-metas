package com.mismetas.ai.application.port.in;

import com.mismetas.ai.domain.GoalSuggestion;
import java.util.List;

/** Solo hay propuestas con {@code PROPOSED}. */
public record CoachReply(Status status, List<GoalSuggestion> suggestions, int remainingToday) {

  public enum Status {
    PROPOSED,
    NEEDS_SUPPORT,
    LIMIT,
    UNAVAILABLE
  }
}
