package com.mismetas.auth.adapter.out.mail;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.mismetas.auth.domain.Email;
import jakarta.mail.Session;
import jakarta.mail.internet.MimeMessage;
import java.io.BufferedReader;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStreamReader;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.nio.charset.StandardCharsets;
import java.util.Properties;
import java.util.concurrent.CompletableFuture;
import org.junit.jupiter.api.Test;

class SmtpMailTest {

  private static final Email ANA = new Email("ana@ejemplo.com");

  @Test
  void rf24_1_elCorreoLlevaElCodigoYNoHablaDeMetas() throws Exception {
    try (var servidor = new ServerSocket(0, 1, InetAddress.getLoopbackAddress())) {
      var recibido = CompletableFuture.supplyAsync(() -> atender(servidor));
      correo(servidor.getLocalPort()).sendRecoveryCode(ANA, "012345");
      var carta = leer(recibido.get());
      assertThat(carta.getAllRecipients()[0]).hasToString("ana@ejemplo.com");
      assertThat(carta.getFrom()[0]).hasToString("Mis metas <avisos@ejemplo.com>");
      assertThat(carta.getSubject()).isEqualTo("Tu código para entrar en Mis metas");
      assertThat((String) carta.getContent()).contains("012345", "15 minutos");
    }
  }

  @Test
  void rf24_6_elAvisoDeGoogleNoLlevaCodigo() throws Exception {
    try (var servidor = new ServerSocket(0, 1, InetAddress.getLoopbackAddress())) {
      var recibido = CompletableFuture.supplyAsync(() -> atender(servidor));
      correo(servidor.getLocalPort()).sendGoogleNotice(ANA);
      assertThat((String) leer(recibido.get()).getContent())
          .contains("Continuar con Google")
          .doesNotContainPattern("[0-9]{6}");
    }
  }

  @Test
  void rnf12_unFalloNoRevelaElCorreoNiElCodigo() throws Exception {
    int cerrado;
    try (var servidor = new ServerSocket(0)) {
      cerrado = servidor.getLocalPort();
    }
    assertThatThrownBy(() -> correo(cerrado).sendRecoveryCode(ANA, "012345"))
        .satisfies(e -> {
          for (var causa = e; causa != null; causa = causa.getCause()) {
            assertThat(causa.toString()).doesNotContain("ana@", "012345", "secreta");
          }
        });
    assertThat(ajustes(1).toString()).doesNotContain("secreta");
  }

  @Test
  void rf24_1_sinServicioNoEstaDisponible() {
    assertThat(new NoMail().isAvailable()).isFalse();
  }

  private static SmtpMail correo(int puerto) {
    return new SmtpMail(ajustes(puerto));
  }

  private static MailProperties ajustes(int puerto) {
    return new MailProperties(
        MailProperties.Provider.SMTP,
        "127.0.0.1",
        puerto,
        MailProperties.Security.NONE,
        "",
        "secreta",
        "avisos@ejemplo.com");
  }

  private static MimeMessage leer(String texto) throws Exception {
    return new MimeMessage(
        Session.getInstance(new Properties()),
        new ByteArrayInputStream(texto.getBytes(StandardCharsets.UTF_8)));
  }

  /** Lo mínimo de SMTP para recibir una carta. */
  private static String atender(ServerSocket servidor) {
    try (var conexion = servidor.accept()) {
      var entrada =
          new BufferedReader(
              new InputStreamReader(conexion.getInputStream(), StandardCharsets.UTF_8));
      var salida = conexion.getOutputStream();
      var carta = new StringBuilder();
      salida.write("220 prueba\r\n".getBytes(StandardCharsets.UTF_8));
      String linea;
      while ((linea = entrada.readLine()) != null) {
        var orden = linea.toUpperCase();
        if (orden.startsWith("DATA")) {
          salida.write("354 adelante\r\n".getBytes(StandardCharsets.UTF_8));
          while (!(linea = entrada.readLine()).equals(".")) {
            carta.append(linea).append("\r\n");
          }
        }
        var fin = orden.startsWith("QUIT");
        salida.write((fin ? "221 adios\r\n" : "250 bien\r\n").getBytes(StandardCharsets.UTF_8));
        if (fin) {
          break;
        }
      }
      return carta.toString();
    } catch (IOException e) {
      throw new IllegalStateException(e);
    }
  }
}
