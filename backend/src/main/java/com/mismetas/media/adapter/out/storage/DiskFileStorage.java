package com.mismetas.media.adapter.out.storage;

import com.mismetas.media.application.port.out.FileStoragePort;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.NoSuchFileException;
import java.nio.file.Path;
import java.util.Optional;

class DiskFileStorage implements FileStoragePort {

  private final Path folder;

  DiskFileStorage(Path folder) {
    this.folder = folder;
  }

  @Override
  public void save(String key, byte[] content) {
    try {
      Files.createDirectories(folder);
      Files.write(folder.resolve(key), content);
    } catch (IOException e) {
      throw new UncheckedIOException(e);
    }
  }

  @Override
  public Optional<byte[]> open(String key) {
    try {
      return Optional.of(Files.readAllBytes(folder.resolve(key)));
    } catch (NoSuchFileException e) {
      return Optional.empty();
    } catch (IOException e) {
      throw new UncheckedIOException(e);
    }
  }

  @Override
  public void delete(String key) {
    try {
      Files.deleteIfExists(folder.resolve(key));
    } catch (IOException e) {
      throw new UncheckedIOException(e);
    }
  }
}
