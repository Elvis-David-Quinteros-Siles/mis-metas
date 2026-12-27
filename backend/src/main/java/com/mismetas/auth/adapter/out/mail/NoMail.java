package com.mismetas.auth.adapter.out.mail;

import com.mismetas.auth.application.port.in.MailUnavailableException;
import com.mismetas.auth.application.port.out.MailPort;
import com.mismetas.auth.domain.Email;

class NoMail implements MailPort {

  @Override
  public boolean isAvailable() {
    return false;
  }

  @Override
  public void sendRecoveryCode(Email to, String code) {
    throw new MailUnavailableException();
  }

  @Override
  public void sendGoogleNotice(Email to) {
    throw new MailUnavailableException();
  }
}
