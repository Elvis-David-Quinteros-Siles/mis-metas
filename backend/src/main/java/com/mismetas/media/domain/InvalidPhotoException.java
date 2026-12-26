package com.mismetas.media.domain;

public class InvalidPhotoException extends RuntimeException {

  public enum Reason {
    TOO_LARGE,
    UNSUPPORTED
  }

  private final Reason reason;

  public InvalidPhotoException(Reason reason) {
    super(reason.name());
    this.reason = reason;
  }

  public Reason reason() {
    return reason;
  }
}
