package com.mismetas.auth.application.port.in;

public class EmailTakenException extends RuntimeException {

  public EmailTakenException() {
    super("El correo ya tiene una cuenta");
  }
}
