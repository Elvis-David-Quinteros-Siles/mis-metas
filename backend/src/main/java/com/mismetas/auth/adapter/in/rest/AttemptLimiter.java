package com.mismetas.auth.adapter.in.rest;

import java.time.Duration;
import java.time.Instant;
import java.util.HashMap;
import java.util.Map;

/** Cuenta intentos por clave en una ventana fija. Vive en memoria: vale para un solo servidor. */
class AttemptLimiter {

  private record Window(Instant endsAt, int attempts) {}

  private final int maxAttempts;
  private final Duration length;
  private final Map<String, Window> windows = new HashMap<>();
  private Instant nextCleanup = Instant.MIN;

  AttemptLimiter(int maxAttempts, Duration length) {
    this.maxAttempts = maxAttempts;
    this.length = length;
  }

  /** Devuelve falso si la clave ya agotó sus intentos. */
  synchronized boolean tryAcquire(String key, Instant now) {
    if (!now.isBefore(nextCleanup)) {
      windows.values().removeIf(w -> !now.isBefore(w.endsAt()));
      nextCleanup = now.plus(length);
    }
    var window = windows.get(key);
    if (window == null || !now.isBefore(window.endsAt())) {
      window = new Window(now.plus(length), 0);
    }
    if (window.attempts() >= maxAttempts) {
      return false;
    }
    windows.put(key, new Window(window.endsAt(), window.attempts() + 1));
    return true;
  }
}
