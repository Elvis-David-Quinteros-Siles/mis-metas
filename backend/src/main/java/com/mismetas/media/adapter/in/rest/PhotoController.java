package com.mismetas.media.adapter.in.rest;

import com.mismetas.media.application.port.in.PhotoUseCase;
import com.mismetas.media.domain.Photo;
import java.io.IOException;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
class PhotoController {

  record UploadedPhoto(UUID id) {}

  private final PhotoUseCase photos;

  PhotoController(PhotoUseCase photos) {
    this.photos = photos;
  }

  @PostMapping("/media")
  @ResponseStatus(HttpStatus.CREATED)
  UploadedPhoto upload(@AuthenticationPrincipal Jwt token, @RequestPart MultipartFile file)
      throws IOException {
    return new UploadedPhoto(photos.upload(userId(token), file.getBytes()));
  }

  @GetMapping("/media/{id}")
  ResponseEntity<byte[]> open(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
    return photos
        .open(userId(token), id)
        .map(content ->
            ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(Photo.MIME_TYPE))
                .body(content))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }
}
