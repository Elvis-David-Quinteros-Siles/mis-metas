package com.mismetas.media.adapter.out.storage;

import java.net.URI;
import java.nio.file.Path;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("mismetas.photos")
record StorageProperties(Storage storage, Path folder, S3 s3) {

  enum Storage {
    DISK,
    S3
  }

  record S3(URI endpoint, String region, String bucket, String accessKey, String secretKey) {

    @Override
    public String toString() {
      return "S3[" + bucket + "]";
    }
  }
}
