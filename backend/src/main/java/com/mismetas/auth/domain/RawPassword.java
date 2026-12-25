package com.mismetas.auth.domain;

/** Contraseña escrita por la persona. Solo existe hasta calcular su hash. */
public record RawPassword(String value) {

  private static final int MIN_LENGTH = 10;
  private static final int MAX_LENGTH = 128;

  public RawPassword {
    if (value == null || value.length() < MIN_LENGTH || value.length() > MAX_LENGTH) {
      throw new InvalidPasswordException();
    }
  }

  @Override
  public String toString() {
    return "RawPassword[oculta]";
  }
}
