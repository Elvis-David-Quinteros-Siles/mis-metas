package com.mismetas.auth.domain;

public class InvalidPasswordException extends RuntimeException {

  public InvalidPasswordException() {
    super("La contraseña no cumple los límites");
  }
}
