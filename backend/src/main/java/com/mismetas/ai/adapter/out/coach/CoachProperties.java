package com.mismetas.ai.adapter.out.coach;

import java.net.URI;
import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/** {@code timeout} es el total, incluido el reintento (S-22). */
@ConfigurationProperties("mismetas.ai")
record CoachProperties(Provider provider, String apiKey, String model, URI url, Duration timeout) {

  enum Provider {
    OFF,
    FAKE,
    CLAUDE
  }

  @Override
  public String toString() {
    return "CoachProperties[" + provider + "]";
  }
}
