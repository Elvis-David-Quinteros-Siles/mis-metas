package com.mismetas.auth.adapter.out.mail;

import com.mismetas.auth.application.port.out.MailPort;
import com.mismetas.auth.domain.Email;
import jakarta.mail.MessagingException;
import java.io.UnsupportedEncodingException;
import java.nio.charset.StandardCharsets;
import org.springframework.mail.MailException;
import org.springframework.mail.javamail.JavaMailSenderImpl;
import org.springframework.mail.javamail.MimeMessageHelper;

class SmtpMail implements MailPort {

  /** El detalle del fallo se pierde a propósito: suele incluir el correo (RNF-12). */
  static class MailFailedException extends RuntimeException {
    MailFailedException(Exception cause) {
      super(cause.getClass().getSimpleName());
    }
  }

  private static final String TIMEOUT_MS = "10000";

  private final JavaMailSenderImpl sender = new JavaMailSenderImpl();
  private final String from;

  SmtpMail(MailProperties properties) {
    from = properties.from();
    sender.setHost(properties.host());
    sender.setPort(properties.port());
    sender.setDefaultEncoding(StandardCharsets.UTF_8.name());
    var hasUser = !properties.user().isEmpty();
    if (hasUser) {
      sender.setUsername(properties.user());
      sender.setPassword(properties.password());
    }
    var options = sender.getJavaMailProperties();
    options.put("mail.smtp.auth", String.valueOf(hasUser));
    options.put("mail.smtp.connectiontimeout", TIMEOUT_MS);
    options.put("mail.smtp.timeout", TIMEOUT_MS);
    options.put("mail.smtp.writetimeout", TIMEOUT_MS);
    options.put("mail.smtp.ssl.checkserveridentity", "true");
    switch (properties.security()) {
      case TLS -> options.put("mail.smtp.ssl.enable", "true");
      case STARTTLS -> {
        options.put("mail.smtp.starttls.enable", "true");
        options.put("mail.smtp.starttls.required", "true");
      }
      case NONE -> {}
    }
  }

  @Override
  public boolean isAvailable() {
    return true;
  }

  @Override
  public void sendRecoveryCode(Email to, String code) {
    send(
        to,
        "Tu código para entrar en Mis metas",
        """
        Hola:

        Tu código para elegir una contraseña nueva en Mis metas es:

        %s

        Sirve durante 15 minutos y una sola vez. No lo compartas con nadie.

        Si no lo pediste, no hace falta que hagas nada: tu contraseña sigue igual.
        """
            .formatted(code));
  }

  @Override
  public void sendGoogleNotice(Email to) {
    send(
        to,
        "Cómo entrar en Mis metas",
        """
        Hola:

        Pediste recuperar tu contraseña de Mis metas, pero tu cuenta no tiene una.
        Abre la app y toca «Continuar con Google» con este mismo correo.

        Si no lo pediste, no hace falta que hagas nada.
        """);
  }

  private void send(Email to, String subject, String text) {
    try {
      var message = sender.createMimeMessage();
      var helper = new MimeMessageHelper(message, StandardCharsets.UTF_8.name());
      helper.setFrom(from, "Mis metas");
      helper.setTo(to.value());
      helper.setSubject(subject);
      helper.setText(text);
      sender.send(message);
    } catch (MailException | MessagingException | UnsupportedEncodingException e) {
      throw new MailFailedException(e);
    }
  }
}
