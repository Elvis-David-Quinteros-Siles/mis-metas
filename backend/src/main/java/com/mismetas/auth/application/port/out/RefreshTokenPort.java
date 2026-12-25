package com.mismetas.auth.application.port.out;

public interface RefreshTokenPort {

  String generate();

  String hash(String token);
}
