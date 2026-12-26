package com.mismetas.auth;

import com.mismetas.auth.application.port.out.AccessTokenPort;
import com.mismetas.auth.application.port.out.GoogleIdentityPort;
import com.mismetas.auth.application.port.out.PasswordHasherPort;
import com.mismetas.auth.application.port.out.RefreshSessionRepositoryPort;
import com.mismetas.auth.application.port.out.RefreshTokenPort;
import com.mismetas.auth.application.port.out.UserRepositoryPort;
import com.mismetas.auth.application.service.AccountService;
import com.mismetas.auth.application.service.AuthService;
import com.mismetas.auth.application.service.GoogleService;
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
  SessionCleanupService sessionCleanupService(
      RefreshSessionRepositoryPort sessions, ClockPort clock) {
    return new SessionCleanupService(sessions, clock);
  }

  @Bean
  AuthService authService(
      UserRepositoryPort users,
      RefreshSessionRepositoryPort sessions,
      PasswordHasherPort hasher,
      RefreshTokenPort refreshTokens,
      AccessTokenPort accessTokens,
      ClockPort clock,
      IdGeneratorPort ids) {
    return new AuthService(users, sessions, hasher, refreshTokens, accessTokens, clock, ids);
  }
}
