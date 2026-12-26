package com.mismetas.media.adapter.in.schedule;

import com.mismetas.media.application.port.in.PhotoCleanupUseCase;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
class PhotoCleanupJob {

  private static final Logger LOG = LoggerFactory.getLogger(PhotoCleanupJob.class);

  private final PhotoCleanupUseCase photos;

  PhotoCleanupJob(PhotoCleanupUseCase photos) {
    this.photos = photos;
  }

  @Scheduled(cron = "${mismetas.photos.cleanup-cron}")
  void run() {
    for (var id : photos.findUnused()) {
      try {
        photos.delete(id);
      } catch (RuntimeException e) {
        LOG.warn("No se pudo borrar una foto sin uso: {}", e.getClass().getSimpleName());
      }
    }
  }
}
