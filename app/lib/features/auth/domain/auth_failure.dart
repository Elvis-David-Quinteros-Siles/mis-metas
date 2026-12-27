enum AuthFailure {
  offline,
  invalidEmail,
  invalidPassword,
  invalidCredentials,
  emailTaken,
  rateLimited,

  /// La persona cerró el selector de Google.
  cancelled,
  googleUnavailable,

  /// El correo ya tiene cuenta: falta su contraseña para unirla.
  linkRequired,
  otherGoogleAccount,

  /// Incorrecto, vencido o ya usado: no se distingue (RF-24.4).
  codeInvalid,
  mailUnavailable,
  unexpected,
}
