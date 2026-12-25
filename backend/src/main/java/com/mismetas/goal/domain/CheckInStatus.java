package com.mismetas.goal.domain;

/** {@code NONE} significa desmarcado: el registro no se borra. */
public enum CheckInStatus {
  DONE,
  MINIMAL,
  NONE;

  public boolean isFulfilled() {
    return this != NONE;
  }
}
