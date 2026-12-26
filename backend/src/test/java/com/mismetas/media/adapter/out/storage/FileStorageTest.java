package com.mismetas.media.adapter.out.storage;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;

import com.mismetas.media.application.port.out.FileStoragePort;
import java.net.URI;
import java.nio.file.Path;
import java.util.UUID;
import java.util.stream.Stream;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.wait.strategy.Wait;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import software.amazon.awssdk.services.s3.S3Client;

/** Las mismas pruebas para los dos adaptadores (T060). */
@Testcontainers
class FileStorageTest {

  @Container
  static final GenericContainer<?> S3 =
      new GenericContainer<>("chrislusf/seaweedfs:4.48")
          .withCommand("mini", "-dir=/data")
          .withEnv("AWS_ACCESS_KEY_ID", "prueba")
          .withEnv("AWS_SECRET_ACCESS_KEY", "clave-de-prueba")
          .withExposedPorts(8333)
          .waitingFor(Wait.forLogMessage(".*S3 +ready.*\\n", 1));

  @TempDir static Path carpeta;

  @BeforeAll
  static void crearBucket() {
    s3().createBucket(b -> b.bucket("fotos"));
  }

  private static S3Client s3() {
    return StorageConfiguration.client(
        new StorageProperties.S3(
            URI.create("http://" + S3.getHost() + ":" + S3.getMappedPort(8333)),
            "us-east-1",
            "fotos",
            "prueba",
            "clave-de-prueba"));
  }

  static Stream<FileStoragePort> adaptadores() {
    return Stream.of(
        new DiskFileStorage(carpeta.resolve("aun-no-existe")), new S3FileStorage(s3(), "fotos"));
  }

  @ParameterizedTest
  @MethodSource("adaptadores")
  void rf07_guardaAbreYBorra(FileStoragePort archivos) {
    var clave = UUID.randomUUID().toString();
    byte[] contenido = {1, 2, 3, 0, -1};
    archivos.save(clave, contenido);
    assertThat(archivos.open(clave)).hasValue(contenido);
    archivos.delete(clave);
    assertThat(archivos.open(clave)).isEmpty();
  }

  @ParameterizedTest
  @MethodSource("adaptadores")
  void rf07_unArchivoQueNoExisteNoEsUnError(FileStoragePort archivos) {
    assertThat(archivos.open("no-existe")).isEmpty();
    assertThatCode(() -> archivos.delete("no-existe")).doesNotThrowAnyException();
  }
}
