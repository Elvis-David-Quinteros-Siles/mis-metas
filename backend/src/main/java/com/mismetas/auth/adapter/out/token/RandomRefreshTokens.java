package com.mismetas.auth.adapter.out.token;

import com.mismetas.auth.application.port.out.RefreshTokenPort;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HexFormat;
import org.springframework.stereotype.Component;

/** Tokens de 256 bits al azar. SHA-256 basta porque no se pueden adivinar. */
@Component
class RandomRefreshTokens implements RefreshTokenPort {

  private final SecureRandom random = new SecureRandom();

  @Override
  public String generate() {
    var bytes = new byte[32];
    random.nextBytes(bytes);
    return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
  }

  @Override
  public String hash(String token) {
    try {
      var digest = MessageDigest.getInstance("SHA-256");
      return HexFormat.of().formatHex(digest.digest(token.getBytes(StandardCharsets.UTF_8)));
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException(e);
    }
  }
}
