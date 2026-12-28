package com.mismetas.ai.domain;

import java.util.List;

/** Todo lo que el proveedor de IA recibe sobre las metas de la persona. */
public record CompanionContext(List<CompanionGoal> goals) {

  public CompanionContext {
    goals = List.copyOf(goals);
  }
}
