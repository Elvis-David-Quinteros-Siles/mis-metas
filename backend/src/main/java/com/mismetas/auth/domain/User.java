package com.mismetas.auth.domain;

import java.time.ZoneId;
import java.util.UUID;

/** {@code passwordHash} o {@code googleSubject} es nulo si la persona no entra de esa forma. */
public record User(
    UUID id, Email email, String passwordHash, String googleSubject, ZoneId timeZone) {

  @Override
  public String toString() {
    return "User[" + id + "]";
  }
}
