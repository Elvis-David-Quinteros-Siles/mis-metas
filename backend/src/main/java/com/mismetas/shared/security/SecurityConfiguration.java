package com.mismetas.shared.security;

import com.mismetas.shared.application.port.out.AccountExistsPort;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.convert.converter.Converter;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.InvalidBearerTokenException;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.security.web.SecurityFilterChain;

@Configuration(proxyBeanMethods = false)
class SecurityConfiguration {

  @Bean
  SecurityFilterChain securityFilterChain(HttpSecurity http, AccountExistsPort accounts)
      throws Exception {
    return http
        // Sin cookies ni sesión de servidor no hay CSRF que evitar.
        .csrf(AbstractHttpConfigurer::disable)
        .formLogin(AbstractHttpConfigurer::disable)
        .httpBasic(AbstractHttpConfigurer::disable)
        .logout(AbstractHttpConfigurer::disable)
        .requestCache(AbstractHttpConfigurer::disable)
        .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .oauth2ResourceServer(
            o -> o.jwt(j -> j.jwtAuthenticationConverter(onlyExistingAccounts(accounts))))
        .authorizeHttpRequests(routes ->
            routes
                .requestMatchers(
                    HttpMethod.POST,
                    "/auth/register",
                    "/auth/login",
                    "/auth/google",
                    "/auth/refresh",
                    "/auth/logout",
                    "/auth/password/forgot",
                    "/auth/password/reset")
                .permitAll()
                .requestMatchers(HttpMethod.GET, "/actuator/health")
                .permitAll()
                .requestMatchers(HttpMethod.POST, "/graphql", "/media")
                .authenticated()
                .requestMatchers(HttpMethod.GET, "/media/*")
                .authenticated()
                .anyRequest()
                .denyAll())
        .build();
  }

  /** Un token vigente deja de servir en cuanto se borra la cuenta. */
  private static Converter<Jwt, AbstractAuthenticationToken> onlyExistingAccounts(
      AccountExistsPort accounts) {
    return token -> {
      if (!accounts.accountExists(UUID.fromString(token.getSubject()))) {
        throw new InvalidBearerTokenException("La cuenta no existe");
      }
      return new JwtAuthenticationToken(token, List.of());
    };
  }
}
