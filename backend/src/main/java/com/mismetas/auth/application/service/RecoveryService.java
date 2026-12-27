package com.mismetas.auth.application.service;

import com.mismetas.auth.application.port.in.AuthTokens;
import com.mismetas.auth.application.port.in.MailUnavailableException;
import com.mismetas.auth.application.port.in.RecoverUseCase;
import com.mismetas.auth.application.port.out.MailPort;
import com.mismetas.auth.domain.Email;
import java.util.Optional;

/** El correo se envía fuera de la transacción: puede tardar varios segundos. */
public class RecoveryService implements RecoverUseCase {

  private final AuthService auth;
  private final MailPort mail;

  public RecoveryService(AuthService auth, MailPort mail) {
    this.auth = auth;
    this.mail = mail;
  }

  @Override
  public void check(String email) {
    new Email(email);
    if (!mail.isAvailable()) {
      throw new MailUnavailableException();
    }
  }

  @Override
  public void sendCode(String email) {
    var to = new Email(email);
    switch (auth.startRecovery(to)) {
      case AuthService.Recovery.WithCode(var code) -> mail.sendRecoveryCode(to, code);
      case AuthService.Recovery.OnlyGoogle() -> mail.sendGoogleNotice(to);
      case AuthService.Recovery.NoAccount() -> {}
    }
  }

  @Override
  public Optional<AuthTokens> resetPassword(String email, String code, String newPassword) {
    return auth.resetPassword(email, code, newPassword);
  }
}
