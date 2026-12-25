package com.mismetas.shared.adapter.out.id;

import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.IdGeneratorPort;
import java.security.SecureRandom;
import java.util.UUID;
import org.springframework.stereotype.Component;

/** UUIDv7 (RFC 9562): 48 bits de tiempo y el resto al azar. */
@Component
class UuidV7Generator implements IdGeneratorPort {

  private final ClockPort clock;
  private final SecureRandom random = new SecureRandom();

  UuidV7Generator(ClockPort clock) {
    this.clock = clock;
  }

  @Override
  public UUID newId() {
    long high = (clock.now().toEpochMilli() << 16) | 0x7000L | (random.nextLong() & 0x0FFFL);
    long low = (random.nextLong() & 0x3FFFFFFFFFFFFFFFL) | 0x8000000000000000L;
    return new UUID(high, low);
  }
}
