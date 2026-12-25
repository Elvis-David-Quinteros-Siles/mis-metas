package com.mismetas.goal.adapter.in.graphql;

import com.mismetas.goal.domain.InvalidGoalException;

record UserError(ErrorCode code, String message, String field) {

  enum ErrorCode {
    VALIDATION,
    NOT_FOUND,
    CONFLICT
  }

  static final UserError NOT_FOUND =
      new UserError(ErrorCode.NOT_FOUND, "No encontramos esa meta", null);

  static final UserError CONFLICT =
      new UserError(ErrorCode.CONFLICT, "La meta cambió en otro teléfono", null);

  static UserError of(InvalidGoalException e) {
    return new UserError(ErrorCode.VALIDATION, "Revisa este dato", e.field());
  }
}
