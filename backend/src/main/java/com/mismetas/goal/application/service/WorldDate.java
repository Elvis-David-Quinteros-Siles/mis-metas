package com.mismetas.goal.application.service;

import com.mismetas.shared.application.port.out.ClockPort;
import java.time.LocalDate;
import java.time.ZoneOffset;

/** La fecha más adelantada del mundo: ningún teléfono puede ir por delante (S-05). */
final class WorldDate {

  private static final ZoneOffset EARLIEST_MIDNIGHT = ZoneOffset.ofHours(14);

  static LocalDate latest(ClockPort clock) {
    return clock.now().atOffset(EARLIEST_MIDNIGHT).toLocalDate();
  }

  private WorldDate() {}
}
