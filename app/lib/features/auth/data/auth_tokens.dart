import 'dart:convert';

class AuthTokens {
  const AuthTokens({
    required this.access,
    required this.accessExpiresAt,
    required this.refresh,
  });

  AuthTokens.fromJson(Map<String, dynamic> json)
    : access = json['accessToken'] as String,
      accessExpiresAt = DateTime.parse(json['accessExpiresAt'] as String),
      refresh = json['refreshToken'] as String;

  final String access;
  final DateTime accessExpiresAt;
  final String refresh;

  /// El `sub` del JWT. Solo sirve para saber de quién son los datos del
  /// teléfono: quien autoriza es siempre el servidor.
  String get userId {
    final claims = utf8.decode(
      base64Url.decode(base64Url.normalize(access.split('.')[1])),
    );
    return (jsonDecode(claims) as Map<String, dynamic>)['sub'] as String;
  }

  Map<String, dynamic> toJson() => {
    'accessToken': access,
    'accessExpiresAt': accessExpiresAt.toIso8601String(),
    'refreshToken': refresh,
  };
}
