package com.mismetas.auth.application.port.in;

public class LinkRequiredException extends RuntimeException {

  public LinkRequiredException() {
    super("El correo ya tiene una cuenta con contraseña");
  }
}
