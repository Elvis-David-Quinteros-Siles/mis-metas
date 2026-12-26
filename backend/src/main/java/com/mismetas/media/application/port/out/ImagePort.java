package com.mismetas.media.application.port.out;

import java.util.Optional;

public interface ImagePort {

  /** La imagen como JPEG nuevo, sin metadatos. Vacío si no es un JPEG, PNG o WebP válido. */
  Optional<byte[]> toJpeg(byte[] content);
}
