package com.mismetas.media.adapter.out.storage;

import com.mismetas.media.application.port.out.FileStoragePort;
import com.mismetas.media.domain.Photo;
import java.util.Optional;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.NoSuchKeyException;

class S3FileStorage implements FileStoragePort {

  private final S3Client s3;
  private final String bucket;

  S3FileStorage(S3Client s3, String bucket) {
    this.s3 = s3;
    this.bucket = bucket;
  }

  @Override
  public void save(String key, byte[] content) {
    s3.putObject(
        r -> r.bucket(bucket).key(key).contentType(Photo.MIME_TYPE),
        RequestBody.fromBytes(content));
  }

  @Override
  public Optional<byte[]> open(String key) {
    try {
      return Optional.of(s3.getObjectAsBytes(r -> r.bucket(bucket).key(key)).asByteArray());
    } catch (NoSuchKeyException e) {
      return Optional.empty();
    }
  }

  @Override
  public void delete(String key) {
    s3.deleteObject(r -> r.bucket(bucket).key(key));
  }
}
