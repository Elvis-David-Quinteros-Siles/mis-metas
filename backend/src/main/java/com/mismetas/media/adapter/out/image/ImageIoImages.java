package com.mismetas.media.adapter.out.image;

import com.mismetas.media.application.port.out.ImagePort;
import java.awt.Color;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.Locale;
import java.util.Optional;
import java.util.Set;
import java.util.concurrent.Semaphore;
import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.ImageWriteParam;
import org.springframework.stereotype.Component;

/** Dibuja la foto en una imagen nueva: así no pasa ningún metadato ni otro contenido oculto. */
@Component
class ImageIoImages implements ImagePort {

  private static final Set<String> FORMATS = Set.of("jpeg", "png", "webp");

  /** Un archivo pequeño puede declarar una imagen enorme y agotar la memoria. */
  private static final long MAX_PIXELS = 24_000_000;

  private static final float QUALITY = 0.85f;

  /** Cada foto abierta puede ocupar cerca de 200 MB: no se convierten más de dos a la vez. */
  private final Semaphore turns = new Semaphore(2);

  ImageIoImages() {
    ImageIO.setUseCache(false);
    ImageIO.scanForPlugins();
  }

  @Override
  public Optional<byte[]> toJpeg(byte[] content) {
    turns.acquireUninterruptibly();
    try {
      return decode(content).map(ImageIoImages::encode);
    } finally {
      turns.release();
    }
  }

  private static Optional<BufferedImage> decode(byte[] content) {
    try (var input = ImageIO.createImageInputStream(new ByteArrayInputStream(content))) {
      var readers = ImageIO.getImageReaders(input);
      if (!readers.hasNext()) {
        return Optional.empty();
      }
      var reader = readers.next();
      try {
        reader.setInput(input, true, true);
        return isAccepted(reader) ? Optional.of(reader.read(0)) : Optional.empty();
      } finally {
        reader.dispose();
      }
    } catch (IOException | RuntimeException e) {
      // Un archivo dañado o manipulado puede fallar de muchas formas.
      return Optional.empty();
    }
  }

  private static boolean isAccepted(ImageReader reader) throws IOException {
    return FORMATS.contains(reader.getFormatName().toLowerCase(Locale.ROOT))
        && (long) reader.getWidth(0) * reader.getHeight(0) <= MAX_PIXELS;
  }

  private static byte[] encode(BufferedImage image) {
    var plain = new BufferedImage(image.getWidth(), image.getHeight(), BufferedImage.TYPE_INT_RGB);
    var canvas = plain.createGraphics();
    canvas.drawImage(image, 0, 0, Color.WHITE, null);
    canvas.dispose();
    var writer = ImageIO.getImageWritersByFormatName("jpeg").next();
    var bytes = new ByteArrayOutputStream();
    try (var output = ImageIO.createImageOutputStream(bytes)) {
      var options = writer.getDefaultWriteParam();
      options.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
      options.setCompressionQuality(QUALITY);
      writer.setOutput(output);
      writer.write(null, new IIOImage(plain, null, null), options);
    } catch (IOException e) {
      throw new IllegalStateException("No se pudo crear el JPEG", e);
    } finally {
      writer.dispose();
    }
    return bytes.toByteArray();
  }
}
