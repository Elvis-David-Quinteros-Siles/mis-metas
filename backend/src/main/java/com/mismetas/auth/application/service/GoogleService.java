package com.mismetas.auth.application.service;

import com.mismetas.auth.application.port.in.AuthTokens;
import com.mismetas.auth.application.port.in.GoogleRejectedException;
import com.mismetas.auth.application.port.in.GoogleUseCase;
import com.mismetas.auth.application.port.out.GoogleIdentityPort;
import java.util.Optional;
import java.util.UUID;

/** Comprueba el token antes de abrir la transacción: puede necesitar una consulta a Google. */
public class GoogleService implements GoogleUseCase {

  private final GoogleIdentityPort google;
  private final AuthService auth;
  private final AccountService accounts;

  public GoogleService(GoogleIdentityPort google, AuthService auth, AccountService accounts) {
    this.google = google;
    this.auth = auth;
    this.accounts = accounts;
  }

  @Override
  public Optional<AuthTokens> enter(String idToken, String timeZone, String password) {
    var identity = google.verify(idToken).orElseThrow(GoogleRejectedException::new);
    return auth.enterWithGoogle(identity, timeZone, password);
  }

  @Override
  public boolean deleteAccount(UUID userId, String idToken) {
    return google.verify(idToken).filter(i -> accounts.deleteWithGoogle(userId, i)).isPresent();
  }
}
