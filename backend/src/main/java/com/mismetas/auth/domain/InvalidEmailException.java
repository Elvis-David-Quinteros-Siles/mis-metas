package com.mismetas.auth.domain;

public class InvalidEmailException extends RuntimeException {

  public InvalidEmailException() {
    super("El correo no es válido");
  }
}
