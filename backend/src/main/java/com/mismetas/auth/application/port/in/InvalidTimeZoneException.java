package com.mismetas.auth.application.port.in;

public class InvalidTimeZoneException extends RuntimeException {

  public InvalidTimeZoneException() {
    super("La zona horaria no existe");
  }
}
