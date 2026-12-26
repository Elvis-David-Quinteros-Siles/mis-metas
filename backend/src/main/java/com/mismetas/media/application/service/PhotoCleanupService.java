package com.mismetas.media.application.service;

import com.mismetas.media.application.port.in.PhotoCleanupUseCase;
import com.mismetas.media.application.port.out.FileStoragePort;
import com.mismetas.media.application.port.out.PhotoRepositoryPort;
import com.mismetas.media.domain.Photo;
import com.mismetas.shared.application.port.out.ClockPort;
import java.util.List;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;

public class PhotoCleanupService implements PhotoCleanupUseCase {

  private final PhotoRepositoryPort photos;
  private final FileStoragePort files;
  private final ClockPort clock;

  public PhotoCleanupService(PhotoRepositoryPort photos, FileStoragePort files, ClockPort clock) {
    this.photos = photos;
    this.files = files;
    this.clock = clock;
  }

  @Override
  @Transactional(readOnly = true)
  public List<UUID> findUnused() {
    return photos.findUnused(clock.now().minus(Photo.UNUSED_TIME));
  }

  /** Si el archivo no se puede borrar, la fila se conserva para intentarlo otro día. */
  @Override
  @Transactional
  public void delete(UUID photoId) {
    photos.deleteIfUnused(photoId).ifPresent(files::delete);
  }
}
