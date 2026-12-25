package com.mismetas.auth.application.port.in;

public interface RegisterUseCase {

  AuthTokens register(String email, String password, String timeZone);
}
