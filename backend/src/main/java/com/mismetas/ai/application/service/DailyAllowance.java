package com.mismetas.ai.application.service;

import com.mismetas.ai.application.port.out.AiUsagePort;
import com.mismetas.ai.application.port.out.CoachUnavailableException;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.UserTimeZonePort;
import java.time.LocalDate;
import java.util.UUID;
import java.util.function.Supplier;

/** Las consultas de IA que cada persona tiene por día (RF-10.3). Una falla no se descuenta. */
class DailyAllowance {

  sealed interface Outcome<T> {
    int remainingToday();

    record Answered<T>(T answer, int remainingToday) implements Outcome<T> {}

    record Limit<T>(int remainingToday) implements Outcome<T> {}

    record Unavailable<T>(int remainingToday) implements Outcome<T> {}
  }

  private final AiUsagePort usage;
  private final UserTimeZonePort zones;
  private final ClockPort clock;
  private final int dailyLimit;

  DailyAllowance(AiUsagePort usage, UserTimeZonePort zones, ClockPort clock, int dailyLimit) {
    this.usage = usage;
    this.zones = zones;
    this.clock = clock;
    this.dailyLimit = dailyLimit;
  }

  <T> Outcome<T> ask(UUID userId, Supplier<T> question) {
    // La devolución va al día en que se preguntó, aunque ya sea otro.
    var today = today(userId);
    if (!usage.take(userId, today, dailyLimit)) {
      return new Outcome.Limit<>(remaining(userId, today));
    }
    T answer;
    try {
      answer = question.get();
    } catch (CoachUnavailableException e) {
      usage.giveBack(userId, today);
      return new Outcome.Unavailable<>(remaining(userId, today));
    } catch (RuntimeException e) {
      usage.giveBack(userId, today);
      throw e;
    }
    return new Outcome.Answered<>(answer, remaining(userId, today));
  }

  int remainingToday(UUID userId) {
    return remaining(userId, today(userId));
  }

  LocalDate today(UUID userId) {
    return LocalDate.ofInstant(clock.now(), zones.timeZone(userId));
  }

  private int remaining(UUID userId, LocalDate date) {
    // El límite pudo bajar durante el día.
    return Math.max(0, dailyLimit - usage.used(userId, date));
  }
}
