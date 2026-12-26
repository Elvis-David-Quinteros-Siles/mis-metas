package com.mismetas.auth.adapter.in.graphql;

import com.mismetas.auth.application.port.in.AccountUseCase;
import com.mismetas.auth.application.port.in.GoogleUseCase;
import com.mismetas.auth.application.port.in.InvalidTimeZoneException;
import com.mismetas.auth.domain.User;
import graphql.GraphQLError;
import java.util.UUID;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.GraphQlExceptionHandler;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.graphql.execution.ErrorType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Controller;

@Controller
class AccountController {

  record UserView(UUID id, String email, String timeZone) {
    static UserView of(User user) {
      return new UserView(user.id(), user.email().value(), user.timeZone().getId());
    }

    @Override
    public String toString() {
      return "UserView[" + id + "]";
    }
  }

  private final AccountUseCase accounts;
  private final GoogleUseCase google;

  AccountController(AccountUseCase accounts, GoogleUseCase google) {
    this.accounts = accounts;
    this.google = google;
  }

  @QueryMapping
  UserView me(@AuthenticationPrincipal Jwt token) {
    return UserView.of(accounts.account(userId(token)));
  }

  @MutationMapping
  UserView updateTimeZone(@AuthenticationPrincipal Jwt token, @Argument String timeZone) {
    return UserView.of(accounts.updateTimeZone(userId(token), timeZone));
  }

  @MutationMapping
  boolean deleteAccount(
      @AuthenticationPrincipal Jwt token, @Argument String password, @Argument String googleToken) {
    return googleToken == null
        ? accounts.deleteAccount(userId(token), password)
        : google.deleteAccount(userId(token), googleToken);
  }

  @GraphQlExceptionHandler
  GraphQLError handle(InvalidTimeZoneException e) {
    return GraphQLError.newError()
        .errorType(ErrorType.BAD_REQUEST)
        .message("La zona horaria no existe")
        .build();
  }

  private static UUID userId(Jwt token) {
    return UUID.fromString(token.getSubject());
  }
}
