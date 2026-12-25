package com.mismetas.auth.adapter.in.rest;

import org.springframework.http.HttpStatus;

/** Error con un código estable. La app pone el texto en español. */
class AuthProblem extends RuntimeException {

  private final HttpStatus status;
  private final String code;

  AuthProblem(HttpStatus status, String code) {
    super(code);
    this.status = status;
    this.code = code;
  }

  HttpStatus status() {
    return status;
  }

  String code() {
    return code;
  }
}
