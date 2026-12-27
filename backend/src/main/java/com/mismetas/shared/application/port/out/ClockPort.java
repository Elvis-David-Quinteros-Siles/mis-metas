package com.mismetas.shared.application.port.out;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;

public interface ClockPort {

  Instant now();

  /** La fecha más adelantada del mundo: ningún teléfono puede ir por delante (S-05). */
  default LocalDate latestDate() {
    return now().atOffset(ZoneOffset.ofHours(14)).toLocalDate();
  }
}
