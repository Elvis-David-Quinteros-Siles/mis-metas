package com.mismetas.ai.domain;

import com.mismetas.goal.domain.InvalidGoalException;
import java.util.List;

public sealed interface CoachAnswer {

  record Proposals(List<GoalSuggestion> suggestions) implements CoachAnswer {

    private static final int MAX = 3;

    public Proposals {
      if (suggestions.isEmpty() || suggestions.size() > MAX) {
        throw new InvalidGoalException("suggestions");
      }
      suggestions = List.copyOf(suggestions);
    }
  }

  /** El deseo puede hacer daño: no se proponen metas (RF-09.5). */
  record NeedsSupport() implements CoachAnswer {}
}
