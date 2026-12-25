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

  Map<String, dynamic> toJson() => {
    'accessToken': access,
    'accessExpiresAt': accessExpiresAt.toIso8601String(),
    'refreshToken': refresh,
  };
}
