package com.mismetas.auth.application.port.in;

public class GoogleUnavailableException extends RuntimeException {

  public GoogleUnavailableException() {
    super("Google no está disponible");
  }
}
