package com.mismetas.auth.adapter.in.rest;

import com.mismetas.auth.application.port.in.AuthTokens;
import com.mismetas.auth.application.port.in.GoogleUseCase;
import com.mismetas.auth.application.port.in.LoginUseCase;
import com.mismetas.auth.application.port.in.LogoutUseCase;
import com.mismetas.auth.application.port.in.RefreshUseCase;
import com.mismetas.auth.application.port.in.RegisterUseCase;
import com.mismetas.shared.application.port.out.ClockPort;
import jakarta.servlet.http.HttpServletRequest;
import java.time.Instant;
import java.util.Locale;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/auth")
@EnableConfigurationProperties(AuthLimitProperties.class)
class AuthController {

  record RegisterRequest(String email, String password, String timeZone) {
    @Override
    public String toString() {
      return "RegisterRequest[oculto]";
    }
  }

  record LoginRequest(String email, String password) {
    @Override
    public String toString() {
      return "LoginRequest[oculto]";
    }
  }

  record GoogleRequest(String idToken, String timeZone, String password) {

    @Override
    public String toString() {
      return "GoogleRequest[oculto]";
    }
  }

  record RefreshRequest(String refreshToken) {
    @Override
    public String toString() {
      return "RefreshRequest[oculto]";
    }
  }

  record TokensResponse(String accessToken, Instant accessExpiresAt, String refreshToken) {
    static TokensResponse of(AuthTokens tokens) {
      return new TokensResponse(
          tokens.accessToken(), tokens.accessExpiresAt(), tokens.refreshToken());
    }

    @Override
    public String toString() {
      return "TokensResponse[oculto]";
    }
  }

  private final RegisterUseCase register;
  private final LoginUseCase login;
  private final GoogleUseCase google;
  private final RefreshUseCase refresh;
  private final LogoutUseCase logout;
  private final ClockPort clock;
  private final AttemptLimiter byAddress;
  private final AttemptLimiter byAccount;

  AuthController(
      RegisterUseCase register,
      LoginUseCase login,
      GoogleUseCase google,
      RefreshUseCase refresh,
      LogoutUseCase logout,
      ClockPort clock,
      AuthLimitProperties limits) {
    this.register = register;
    this.login = login;
    this.google = google;
    this.refresh = refresh;
    this.logout = logout;
    this.clock = clock;
    this.byAddress = new AttemptLimiter(limits.perAddress(), limits.window());
    this.byAccount = new AttemptLimiter(limits.perAccount(), limits.window());
  }

  @PostMapping("/register")
  @ResponseStatus(HttpStatus.CREATED)
  TokensResponse register(@RequestBody RegisterRequest body, HttpServletRequest request) {
    limitAddress(request);
    return TokensResponse.of(register.register(body.email(), body.password(), body.timeZone()));
  }

  @PostMapping("/login")
  TokensResponse login(@RequestBody LoginRequest body, HttpServletRequest request) {
    limitAddress(request);
    limitAccount(body.email());
    return login
        .login(body.email(), body.password())
        .map(TokensResponse::of)
        .orElseThrow(() -> new AuthProblem(HttpStatus.UNAUTHORIZED, "INVALID_CREDENTIALS"));
  }

  @PostMapping("/google")
  TokensResponse google(@RequestBody GoogleRequest body, HttpServletRequest request) {
    limitAddress(request);
    return google
        .enter(body.idToken(), body.timeZone(), body.password())
        .map(TokensResponse::of)
        .orElseThrow(() -> new AuthProblem(HttpStatus.UNAUTHORIZED, "INVALID_CREDENTIALS"));
  }

  @PostMapping("/refresh")
  TokensResponse refresh(@RequestBody RefreshRequest body, HttpServletRequest request) {
    limitAddress(request);
    return refresh
        .refresh(body.refreshToken())
        .map(TokensResponse::of)
        .orElseThrow(() -> new AuthProblem(HttpStatus.UNAUTHORIZED, "SESSION_REJECTED"));
  }

  @PostMapping("/logout")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  void logout(@RequestBody RefreshRequest body, HttpServletRequest request) {
    limitAddress(request);
    logout.logout(body.refreshToken());
  }

  private void limitAddress(HttpServletRequest request) {
    require(byAddress.tryAcquire(request.getRemoteAddr(), clock.now()));
  }

  private void limitAccount(String email) {
    var key = email == null ? "" : email.strip().toLowerCase(Locale.ROOT);
    require(byAccount.tryAcquire(key, clock.now()));
  }

  private static void require(boolean allowed) {
    if (!allowed) {
      throw new AuthProblem(HttpStatus.TOO_MANY_REQUESTS, "RATE_LIMITED");
    }
  }
}
