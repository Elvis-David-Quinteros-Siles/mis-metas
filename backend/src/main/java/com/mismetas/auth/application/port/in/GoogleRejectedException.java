package com.mismetas.auth.application.port.in;

public class GoogleRejectedException extends RuntimeException {

  public GoogleRejectedException() {
    super("Google no reconoce a la persona");
  }
}
