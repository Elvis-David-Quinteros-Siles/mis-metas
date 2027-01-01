package com.mismetas.media;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;

import com.jayway.jsonpath.JsonPath;
import com.mismetas.IntegrationTest;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.goal.application.port.in.CreateGoalCommand;
import com.mismetas.goal.application.port.in.GoalUseCase;
import com.mismetas.goal.domain.DayPart;
import com.mismetas.goal.domain.GoalDetails;
import com.mismetas.goal.domain.InvalidGoalException;
import com.mismetas.goal.domain.Rhythm;
import com.mismetas.media.application.port.in.PhotoCleanupUseCase;
import com.mismetas.media.application.port.out.FileStoragePort;
import java.awt.Color;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.Base64;
import java.util.Set;
import java.util.UUID;
import java.util.zip.CRC32;
import javax.imageio.ImageIO;
import org.assertj.core.api.Assertions;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;

@IntegrationTest
class PhotoTest {

  private static final byte[] WEBP =
      Base64.getDecoder()
          .decode(
              "UklGRk4AAABXRUJQVlA4IEIAAACQAwCdASooAB4APm02l0ikIyIhJWgAgA2JZwB2APwAAFjPGrQAAP7v3l///CrcMQvH//97BfdgvuwX+vPiB8AAAAA=");

  @Autowired MockMvc mvc;
  @Autowired RegisterUseCase registro;
  @Autowired GoalUseCase metas;
  @Autowired PhotoCleanupUseCase limpieza;
  @Autowired FileStoragePort archivos;
  @Autowired JdbcClient jdbc;

  private UUID ana;

  @BeforeEach
  void registrar() {
    ana = persona();
  }

  @Test
  void rf07_3_aceptaJpegPngYWebpYDevuelveJpeg() throws Exception {
    for (var foto : new byte[][] {imagen("jpeg"), imagen("png"), WEBP}) {
      var leida = leer(ana, subida(ana, foto));
      assertThat(leida.getStatus()).isEqualTo(200);
      assertThat(leida.getContentType()).isEqualTo("image/jpeg");
      var imagen = ImageIO.read(new ByteArrayInputStream(leida.getContentAsByteArray()));
      assertThat(imagen.getWidth()).isEqualTo(40);
      assertThat(new Color(imagen.getRGB(20, 15)).getRed()).isGreaterThan(200);
    }
  }

  @Test
  void rf07_3_unArchivoFalsoSeRechazaAunqueDigaSerJpeg() throws Exception {
    var texto = "<script>no soy una foto</script>".getBytes(StandardCharsets.UTF_8);
    var cortada = Arrays.copyOf(imagen("png"), 60);
    var gif = imagen("gif");
    for (var falso : new byte[][] {texto, cortada, gif, {}}) {
      assertThat(subir(ana, falso).getStatus()).isEqualTo(415);
    }
    assertThat(contar()).isZero();
  }

  @Test
  void rf07_3_masDe5MbSeRechaza() throws Exception {
    var limite = Arrays.copyOf(imagen("jpeg"), 5 * 1024 * 1024);
    assertThat(subir(ana, limite).getStatus()).isEqualTo(201);
    var grande = Arrays.copyOf(limite, limite.length + 1);
    assertThat(subir(ana, grande).getStatus()).isEqualTo(413);
  }

  @Test
  void rf07_3_unArchivoPequenoQueDeclaraUnaImagenEnormeSeRechaza() throws Exception {
    var png = imagen("png");
    ByteBuffer.wrap(png).putInt(16, 50_000).putInt(20, 50_000);
    var suma = new CRC32();
    suma.update(png, 12, 17);
    ByteBuffer.wrap(png).putInt(29, (int) suma.getValue());
    assertThat(subir(ana, png).getStatus()).isEqualTo(415);
  }

  @Test
  void rf07_2_losMetadatosDesaparecen() throws Exception {
    var secreto = "Exif\0\0GPS -16.5000 -68.1500";
    var jpeg = imagen("jpeg");
    var datos = secreto.getBytes(StandardCharsets.ISO_8859_1);
    var conUbicacion = new ByteArrayOutputStream();
    conUbicacion.write(jpeg, 0, 2);
    conUbicacion.write(
        ByteBuffer.allocate(4)
            .putShort((short) 0xFFE1)
            .putShort((short) (datos.length + 2))
            .array());
    conUbicacion.write(datos);
    conUbicacion.write(jpeg, 2, jpeg.length - 2);
    conUbicacion.write("oculto al final".getBytes(StandardCharsets.ISO_8859_1));

    var guardada = leer(ana, subida(ana, conUbicacion.toByteArray())).getContentAsByteArray();
    assertThat(new String(guardada, StandardCharsets.ISO_8859_1))
        .doesNotContain("Exif", "GPS", "-16.5", "oculto");
  }

  @Test
  void rf07_5_unaFotoAjenaRespondeIgualQueUnaInexistente() throws Exception {
    var foto = subida(ana, imagen("jpeg"));
    var ajena = leer(persona(), foto);
    var inexistente = leer(ana, UUID.randomUUID());
    assertThat(ajena.getStatus()).isEqualTo(404);
    assertThat(inexistente.getStatus()).isEqualTo(404);
    assertThat(ajena.getContentAsByteArray()).isEqualTo(inexistente.getContentAsByteArray());
  }

  @Test
  void rf07_5_sinSesionNoSePuedeSubirNiVer() throws Exception {
    var foto = subida(ana, imagen("jpeg"));
    assertThat(mvc.perform(get("/media/" + foto)).andReturn().getResponse().getStatus())
        .isEqualTo(401);
    var archivo = new MockMultipartFile("file", imagen("jpeg"));
    assertThat(mvc.perform(multipart("/media").file(archivo)).andReturn().getResponse().getStatus())
        .isEqualTo(401);
  }

  @Test
  void rf07_unaMetaSoloAceptaFotosPropias() throws Exception {
    var ajena = subida(persona(), imagen("jpeg"));
    Assertions.assertThatThrownBy(() -> crearMeta(ajena)).isInstanceOf(InvalidGoalException.class);
    var propia = subida(ana, imagen("jpeg"));
    crearMeta(propia);
    assertThat(foto("goals", "photo_id", propia)).isEqualTo(1);
  }

  @Test
  void rf07_laLimpiezaBorraSoloLoQueNadieUsa() throws Exception {
    var reciente = subida(ana, imagen("jpeg"));
    var sinMeta = subida(ana, imagen("jpeg"));
    var conMeta = subida(ana, imagen("jpeg"));
    crearMeta(conMeta);
    envejecer(sinMeta);
    envejecer(conMeta);
    var clave = clave(sinMeta);

    limpiar();
    assertThat(leer(ana, sinMeta).getStatus()).isEqualTo(404);
    assertThat(archivos.open(clave)).isEmpty();
    assertThat(leer(ana, reciente).getStatus()).isEqualTo(200);
    assertThat(leer(ana, conMeta).getStatus()).isEqualTo(200);
  }

  @Test
  void rf08_3_alEliminarLaMetaSeBorraSuFoto() throws Exception {
    var foto = subida(ana, imagen("jpeg"));
    crearMeta(foto);
    envejecer(foto);
    var pendientes = limpieza.findUnused();
    assertThat(pendientes).doesNotContain(foto);
    limpieza.delete(foto);
    assertThat(leer(ana, foto).getStatus()).isEqualTo(200);

    jdbc.sql("delete from goals where user_id = ?").param(ana).update();
    limpiar();
    assertThat(foto("media_files", "id", foto)).isZero();
  }

  @Test
  void rf01_6_alBorrarLaCuentaSeBorranSusArchivos() throws Exception {
    var foto = subida(ana, imagen("jpeg"));
    crearMeta(foto);
    var clave = clave(foto);
    jdbc.sql("delete from users where id = ?").param(ana).update();
    limpiar();
    assertThat(archivos.open(clave)).isEmpty();
    assertThat(foto("media_files", "id", foto)).isZero();
  }

  private void limpiar() {
    limpieza.findUnused().forEach(limpieza::delete);
  }

  private void crearMeta(UUID foto) {
    var datos = new GoalDetails("Leer", DayPart.NIGHT, null, null, null, foto);
    metas.create(
        ana,
        UUID.randomUUID(),
        new CreateGoalCommand(
            UUID.randomUUID(),
            datos,
            Rhythm.on(Set.of(DayOfWeek.MONDAY)),
            LocalDate.parse("2026-01-05")));
  }

  private void envejecer(UUID foto) {
    jdbc.sql(
            "update media_files set created_at = now() - interval '24 hours 1 minute' where id = ?")
        .param(foto)
        .update();
  }

  private String clave(UUID foto) {
    return jdbc.sql("select storage_key from media_files where id = ?")
        .param(foto)
        .query(String.class)
        .single();
  }

  private int foto(String tabla, String columna, UUID id) {
    return jdbc.sql("select count(*) from " + tabla + " where " + columna + " = ?")
        .param(id)
        .query(Integer.class)
        .single();
  }

  private int contar() {
    return foto("media_files", "user_id", ana);
  }

  private UUID subida(UUID persona, byte[] foto) throws Exception {
    var respuesta = subir(persona, foto);
    assertThat(respuesta.getStatus()).isEqualTo(201);
    return UUID.fromString(JsonPath.read(respuesta.getContentAsString(), "$.id"));
  }

  private MockHttpServletResponse subir(UUID persona, byte[] foto) throws Exception {
    var archivo = new MockMultipartFile("file", "../mi casa.jpg", "image/jpeg", foto);
    return mvc.perform(
            multipart("/media").file(archivo).with(jwt().jwt(j -> j.subject(persona.toString()))))
        .andReturn()
        .getResponse();
  }

  private MockHttpServletResponse leer(UUID persona, UUID foto) throws Exception {
    return mvc.perform(get("/media/" + foto).with(jwt().jwt(j -> j.subject(persona.toString()))))
        .andReturn()
        .getResponse();
  }

  private UUID persona() {
    var correo = "f" + UUID.randomUUID() + "@ejemplo.com";
    registro.register(correo, "una clave larga", "America/La_Paz");
    return jdbc.sql("select id from users where email = ?")
        .param(correo)
        .query(UUID.class)
        .single();
  }

  private static byte[] imagen(String formato) throws Exception {
    var imagen = new BufferedImage(40, 30, BufferedImage.TYPE_INT_RGB);
    var dibujo = imagen.createGraphics();
    dibujo.setColor(Color.RED);
    dibujo.fillRect(0, 0, 40, 30);
    dibujo.dispose();
    var bytes = new ByteArrayOutputStream();
    ImageIO.write(imagen, formato, bytes);
    return bytes.toByteArray();
  }
}
