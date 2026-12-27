package com.mismetas.auth.application.port.out;

public interface RecoveryCodePort {

  /** Seis cifras que no se pueden predecir. */
  String generate();
}
