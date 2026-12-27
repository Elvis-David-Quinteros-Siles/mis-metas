package com.mismetas.auth.adapter.out.token;

import com.mismetas.auth.application.port.out.RecoveryCodePort;
import java.security.SecureRandom;
import org.springframework.stereotype.Component;

@Component
class RandomRecoveryCodes implements RecoveryCodePort {

  private final SecureRandom random = new SecureRandom();

  @Override
  public String generate() {
    return "%06d".formatted(random.nextInt(1_000_000));
  }
}
