package com.mismetas.auth.domain;

import java.time.ZoneId;
import java.util.UUID;

public record User(UUID id, Email email, String passwordHash, ZoneId timeZone) {

  @Override
  public String toString() {
    return "User[" + id + "]";
  }
}
