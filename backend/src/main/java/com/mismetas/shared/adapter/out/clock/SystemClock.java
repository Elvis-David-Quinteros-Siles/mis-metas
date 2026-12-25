package com.mismetas.shared.adapter.out.clock;

import com.mismetas.shared.application.port.out.ClockPort;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import org.springframework.stereotype.Component;

@Component
class SystemClock implements ClockPort {

  /** Con la misma precisión que PostgreSQL, para que lo guardado y lo leído sean iguales. */
  @Override
  public Instant now() {
    return Instant.now().truncatedTo(ChronoUnit.MICROS);
  }
}
