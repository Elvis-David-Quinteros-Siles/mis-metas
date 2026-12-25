package com.mismetas.goal.application.port.in;

/** Distingue un campo que no se envió de uno que se envía vacío para borrarlo. */
public record Change<T>(boolean present, T value) {

  public static <T> Change<T> keep() {
    return new Change<>(false, null);
  }

  public static <T> Change<T> to(T value) {
    return new Change<>(true, value);
  }

  public T or(T current) {
    return present ? value : current;
  }

  @Override
  public String toString() {
    return "Change[oculto]";
  }
}
