package com.mismetas.ai.application.port.in;

/** Solo hay {@code value} con {@code ANSWERED}. */
public record CompanionReply<T>(Status status, T value, int remainingToday) {

  public enum Status {
    ANSWERED,
    NEEDS_SUPPORT,
    LIMIT,
    UNAVAILABLE
  }
}
