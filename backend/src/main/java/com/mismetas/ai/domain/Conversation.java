package com.mismetas.ai.domain;

import com.mismetas.ai.domain.ChatMessage.Author;
import com.mismetas.goal.domain.InvalidGoalException;
import java.util.List;

/** El mensaje nuevo y los anteriores, del más antiguo al más nuevo. */
public record Conversation(List<ChatMessage> history, ChatMessage message) {

  public static final int HISTORY_LIMIT = 10;

  public Conversation {
    if (history.size() > HISTORY_LIMIT) {
      throw new InvalidGoalException("history");
    }
    history = List.copyOf(history);
    if (message.author() != Author.PERSON) {
      throw new InvalidGoalException("message");
    }
  }

  @Override
  public String toString() {
    return "Conversation[oculto]";
  }
}
