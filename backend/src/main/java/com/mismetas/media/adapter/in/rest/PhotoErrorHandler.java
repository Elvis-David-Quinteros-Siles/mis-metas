package com.mismetas.media.adapter.in.rest;

import com.mismetas.media.domain.InvalidPhotoException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.multipart.MultipartException;
import org.springframework.web.multipart.support.MissingServletRequestPartException;

/** Es general porque un archivo demasiado grande falla antes de llegar a un controlador. */
@RestControllerAdvice
class PhotoErrorHandler {

  @ExceptionHandler
  ResponseEntity<Void> handle(InvalidPhotoException e) {
    return status(
        switch (e.reason()) {
          case TOO_LARGE -> HttpStatus.CONTENT_TOO_LARGE;
          case UNSUPPORTED -> HttpStatus.UNSUPPORTED_MEDIA_TYPE;
        });
  }

  @ExceptionHandler
  ResponseEntity<Void> handle(MaxUploadSizeExceededException e) {
    return status(HttpStatus.CONTENT_TOO_LARGE);
  }

  @ExceptionHandler({MultipartException.class, MissingServletRequestPartException.class})
  ResponseEntity<Void> badRequest() {
    return status(HttpStatus.BAD_REQUEST);
  }

  private static ResponseEntity<Void> status(HttpStatus status) {
    return ResponseEntity.status(status).build();
  }
}
