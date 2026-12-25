package com.mismetas.auth.application.port.in;

public interface SessionCleanupUseCase {

  void deleteExpired();
}
