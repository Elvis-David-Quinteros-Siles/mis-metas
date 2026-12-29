package com.mismetas.ai.domain;

import com.mismetas.goal.domain.GoalText;
import com.mismetas.goal.domain.InvalidGoalException;

/** Un mensaje de la conversación (RF-23.2). */
public record ChatMessage(Author author, String text) {

  public enum Author {
    PERSON,
    COACH
  }

  public static final int PERSON_LIMIT = 500;

  public ChatMessage {
    if (author == null) {
      throw new InvalidGoalException("history");
    }
    var limit = author == Author.PERSON ? PERSON_LIMIT : ChatAnswer.REPLY_LIMIT;
    text = GoalText.required("message", text, limit);
  }

  @Override
  public String toString() {
    return "ChatMessage[oculto]";
  }
}
