package com.mismetas.auth.domain;

import java.util.Locale;
import java.util.regex.Pattern;

/** Correo normalizado: sin espacios en los extremos y en minúsculas. */
public record Email(String value) {

  private static final int MAX_LENGTH = 254;
  private static final Pattern FORMAT = Pattern.compile("[^\\s@]+@[^\\s@.]+(\\.[^\\s@.]+)+");

  public Email {
    if (value == null) {
      throw new InvalidEmailException();
    }
    value = value.strip().toLowerCase(Locale.ROOT);
    if (value.length() > MAX_LENGTH || !FORMAT.matcher(value).matches()) {
      throw new InvalidEmailException();
    }
  }

  @Override
  public String toString() {
    return "Email[oculto]";
  }
}
