package com.mismetas.goal.domain;

/** Un dato no cumple las reglas. Lleva el nombre del campo, nunca su contenido. */
public class InvalidGoalException extends RuntimeException {

  private final String field;

  public InvalidGoalException(String field) {
    super("Campo no válido: " + field);
    this.field = field;
  }

  public String field() {
    return field;
  }
}
