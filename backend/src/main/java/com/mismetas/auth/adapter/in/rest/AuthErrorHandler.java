package com.mismetas.auth.adapter.in.rest;

import com.mismetas.auth.application.port.in.EmailTakenException;
import com.mismetas.auth.application.port.in.InvalidTimeZoneException;
import com.mismetas.auth.domain.InvalidEmailException;
import com.mismetas.auth.domain.InvalidPasswordException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice(assignableTypes = AuthController.class)
class AuthErrorHandler {

  @ExceptionHandler
  ProblemDetail handle(AuthProblem e) {
    return problem(e.status(), e.code());
  }

  @ExceptionHandler
  ProblemDetail handle(InvalidEmailException e) {
    return problem(HttpStatus.BAD_REQUEST, "INVALID_EMAIL");
  }

  @ExceptionHandler
  ProblemDetail handle(InvalidPasswordException e) {
    return problem(HttpStatus.BAD_REQUEST, "INVALID_PASSWORD");
  }

  @ExceptionHandler
  ProblemDetail handle(InvalidTimeZoneException e) {
    return problem(HttpStatus.BAD_REQUEST, "INVALID_TIME_ZONE");
  }

  @ExceptionHandler
  ProblemDetail handle(EmailTakenException e) {
    return problem(HttpStatus.CONFLICT, "EMAIL_TAKEN");
  }

  @ExceptionHandler
  ProblemDetail handle(HttpMessageNotReadableException e) {
    return problem(HttpStatus.BAD_REQUEST, "INVALID_REQUEST");
  }

  private static ProblemDetail problem(HttpStatus status, String code) {
    var problem = ProblemDetail.forStatus(status);
    problem.setProperty("code", code);
    return problem;
  }
}
