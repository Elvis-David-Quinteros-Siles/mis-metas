package com.mismetas.shared.graphql;

import graphql.GraphQLError;
import org.springframework.graphql.data.method.annotation.GraphQlExceptionHandler;
import org.springframework.graphql.execution.ErrorType;
import org.springframework.validation.BindException;
import org.springframework.web.bind.annotation.ControllerAdvice;

/** Un argumento mal formado, como un id que no es un UUID. No se escribe en los registros. */
@ControllerAdvice
class BadArgumentsHandler {

  @GraphQlExceptionHandler
  GraphQLError handle(BindException e) {
    return GraphQLError.newError()
        .errorType(ErrorType.BAD_REQUEST)
        .message("La petición tiene un dato mal formado")
        .build();
  }
}
