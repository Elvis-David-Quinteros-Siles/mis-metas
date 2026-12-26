package com.mismetas.media;

import com.mismetas.media.application.port.out.FileStoragePort;
import com.mismetas.media.application.port.out.ImagePort;
import com.mismetas.media.application.port.out.PhotoRepositoryPort;
import com.mismetas.media.application.service.PhotoCleanupService;
import com.mismetas.media.application.service.PhotoService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.IdGeneratorPort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class MediaConfiguration {

  @Bean
  PhotoService photoService(
      PhotoRepositoryPort photos,
      FileStoragePort files,
      ImagePort images,
      IdGeneratorPort ids,
      ClockPort clock) {
    return new PhotoService(photos, files, images, ids, clock);
  }

  @Bean
  PhotoCleanupService photoCleanupService(
      PhotoRepositoryPort photos, FileStoragePort files, ClockPort clock) {
    return new PhotoCleanupService(photos, files, clock);
  }
}
