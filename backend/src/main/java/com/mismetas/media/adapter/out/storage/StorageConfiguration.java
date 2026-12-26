package com.mismetas.media.adapter.out.storage;

import com.mismetas.media.application.port.out.FileStoragePort;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import software.amazon.awssdk.auth.credentials.AwsBasicCredentials;
import software.amazon.awssdk.auth.credentials.StaticCredentialsProvider;
import software.amazon.awssdk.core.checksums.RequestChecksumCalculation;
import software.amazon.awssdk.core.checksums.ResponseChecksumValidation;
import software.amazon.awssdk.http.urlconnection.UrlConnectionHttpClient;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.s3.S3Client;

@Configuration(proxyBeanMethods = false)
@EnableConfigurationProperties(StorageProperties.class)
class StorageConfiguration {

  @Bean
  FileStoragePort fileStorage(StorageProperties properties) {
    return switch (properties.storage()) {
      case DISK -> new DiskFileStorage(properties.folder());
      case S3 -> new S3FileStorage(client(properties.s3()), properties.s3().bucket());
    };
  }

  static S3Client client(StorageProperties.S3 s3) {
    var credentials = AwsBasicCredentials.create(s3.accessKey(), s3.secretKey());
    return S3Client.builder()
        .endpointOverride(s3.endpoint())
        .region(Region.of(s3.region()))
        .credentialsProvider(StaticCredentialsProvider.create(credentials))
        .httpClientBuilder(UrlConnectionHttpClient.builder())
        // Los servicios compatibles no siempre admiten subdominios ni las sumas nuevas de AWS.
        .forcePathStyle(true)
        .requestChecksumCalculation(RequestChecksumCalculation.WHEN_REQUIRED)
        .responseChecksumValidation(ResponseChecksumValidation.WHEN_REQUIRED)
        .build();
  }
}
