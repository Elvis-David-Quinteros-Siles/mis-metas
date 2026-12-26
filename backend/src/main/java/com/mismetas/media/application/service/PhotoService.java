package com.mismetas.media.application.service;

import com.mismetas.media.application.port.in.PhotoUseCase;
import com.mismetas.media.application.port.out.FileStoragePort;
import com.mismetas.media.application.port.out.ImagePort;
import com.mismetas.media.application.port.out.PhotoRepositoryPort;
import com.mismetas.media.domain.InvalidPhotoException;
import com.mismetas.media.domain.InvalidPhotoException.Reason;
import com.mismetas.media.domain.Photo;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.IdGeneratorPort;
import java.util.Optional;
import java.util.UUID;

public class PhotoService implements PhotoUseCase {

  private final PhotoRepositoryPort photos;
  private final FileStoragePort files;
  private final ImagePort images;
  private final IdGeneratorPort ids;
  private final ClockPort clock;

  public PhotoService(
      PhotoRepositoryPort photos,
      FileStoragePort files,
      ImagePort images,
      IdGeneratorPort ids,
      ClockPort clock) {
    this.photos = photos;
    this.files = files;
    this.images = images;
    this.ids = ids;
    this.clock = clock;
  }

  /**
   * Primero la fila y después el archivo, sin una transacción común: si algo falla en medio, queda
   * una fila sin meta que la limpieza borra, y nunca un archivo perdido.
   */
  @Override
  public UUID upload(UUID userId, byte[] content) {
    if (content.length > Photo.MAX_UPLOAD_BYTES) {
      throw new InvalidPhotoException(Reason.TOO_LARGE);
    }
    var jpeg =
        images.toJpeg(content).orElseThrow(() -> new InvalidPhotoException(Reason.UNSUPPORTED));
    var key = UUID.randomUUID().toString();
    var photo = new Photo(ids.newId(), userId, key, jpeg.length, clock.now());
    photos.insert(photo);
    files.save(key, jpeg);
    return photo.id();
  }

  @Override
  public Optional<byte[]> open(UUID userId, UUID photoId) {
    return photos.find(userId, photoId).flatMap(photo -> files.open(photo.storageKey()));
  }
}
