package com.mismetas.ai.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;
import java.util.List;

public sealed interface ChatAnswer {

  /** Las respuestas son breves (RF-23.2). */
  int REPLY_LIMIT = 800;

  record Reply(String text, List<Proposal> proposals) implements ChatAnswer {

    private static final int MAX = 3;

    public Reply {
      text = GoalText.required("reply", text, REPLY_LIMIT);
      if (proposals.size() > MAX) {
        throw new InvalidGoalException("proposals");
      }
      proposals = List.copyOf(proposals);
    }

    @Override
    public String toString() {
      return "Reply[oculto]";
    }
  }

  /**
   * Nada se guarda hasta que la persona lo acepta (RF-23.3).
   *
   * @param goalNumber la meta que cambia, o nulo si es nueva
   */
  record Proposal(Integer goalNumber, GoalSuggestion suggestion) {}

  /** El mensaje indica peligro: no se proponen metas (RF-23.4). */
  record NeedsSupport() implements ChatAnswer {}
}
