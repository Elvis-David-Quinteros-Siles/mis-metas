package com.mismetas.auth;

import com.mismetas.auth.application.port.out.AccessTokenPort;
import com.mismetas.auth.application.port.out.GoogleIdentityPort;
import com.mismetas.auth.application.port.out.MailPort;
import com.mismetas.auth.application.port.out.PasswordHasherPort;
import com.mismetas.auth.application.port.out.PasswordResetRepositoryPort;
import com.mismetas.auth.application.port.out.RecoveryCodePort;
import com.mismetas.auth.application.port.out.RefreshSessionRepositoryPort;
import com.mismetas.auth.application.port.out.RefreshTokenPort;
import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.application.service.AccountService;
import com.mismetas.auth.application.service.AuthService;
import com.mismetas.auth.application.service.GoogleService;
import com.mismetas.auth.application.service.RecoveryService;
import com.mismetas.auth.application.service.SessionCleanupService;
import com.mismetas.shared.application.port.out.ClockPort;
import com.mismetas.shared.application.port.out.IdGeneratorPort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class AuthConfiguration {

  @Bean
  AccountService accountService(UserRepositoryPort users, PasswordHasherPort hasher) {
    return new AccountService(users, hasher);
  }

  @Bean
  GoogleService googleService(
      GoogleIdentityPort google, AuthService auth, AccountService accounts) {
    return new GoogleService(google, auth, accounts);
  }

  @Bean
  RecoveryService recoveryService(AuthService auth, MailPort mail) {
    return new RecoveryService(auth, mail);
  }

  @Bean
  SessionCleanupService sessionCleanupService(
      RefreshSessionRepositoryPort sessions, PasswordResetRepositoryPort resets, ClockPort clock) {
    return new SessionCleanupService(sessions, resets, clock);
  }

  @Bean
  AuthService authService(
      UserRepositoryPort users,
      RefreshSessionRepositoryPort sessions,
      PasswordResetRepositoryPort resets,
      RecoveryCodePort recoveryCodes,
      PasswordHasherPort hasher,
      RefreshTokenPort refreshTokens,
      AccessTokenPort accessTokens,
      ClockPort clock,
      IdGeneratorPort ids) {
    return new AuthService(
        users, sessions, resets, recoveryCodes, hasher, refreshTokens, accessTokens, clock, ids);
  }
}
