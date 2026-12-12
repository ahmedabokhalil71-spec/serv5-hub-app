class AuthResult {
  const AuthResult({
    this.isAuthenticated = false,
    this.accessToken,
    this.refreshToken,
    this.tokenType,
    this.expiresInSeconds,
    this.refreshExpiresInSeconds,
    this.accessExpiresAt,
    this.refreshExpiresAt,
    this.role,
    this.permissions,
    this.profile,
    this.employee,
    this.user,
  });

  final bool isAuthenticated;
  final String? accessToken;
  final String? refreshToken;
  final String? tokenType;
  final int? expiresInSeconds;
  final int? refreshExpiresInSeconds;
  final String? accessExpiresAt;
  final String? refreshExpiresAt;
  final String? role;
  final Map<String, dynamic>? permissions;
  final Map<String, dynamic>? profile;
  final Map<String, dynamic>? employee;
  final Map<String, dynamic>? user;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    final dynamic rawData = json['data'];
    final Map<String, dynamic>? data = rawData is Map
        ? Map<String, dynamic>.from(rawData)
        : null;
    final dynamic rawEmployee = data?['employee'];
    final dynamic rawUser = data?['user'];
    final dynamic rawProfile = data?['profile'];
    final dynamic rawPermissions = data?['permissions'];

    String? readString(String key) {
      final String? value = data?[key]?.toString().trim();
      return value == null || value.isEmpty ? null : value;
    }

    int? readInt(dynamic raw) {
      if (raw is num) return raw.toInt();
      return int.tryParse(raw?.toString() ?? '');
    }

    final String? token = readString('access_token') ?? readString('token');
    final int? expiresInSeconds = readInt(
      data?['expires_in_seconds'] ?? data?['expires_in'],
    );
    final int? refreshExpiresInSeconds = readInt(
      data?['refresh_expires_in_seconds'] ?? data?['refresh_expires_in'],
    );
    return AuthResult(
      isAuthenticated: token != null && token.isNotEmpty,
      accessToken: token,
      refreshToken: readString('refresh_token'),
      tokenType: readString('token_type'),
      expiresInSeconds: expiresInSeconds,
      refreshExpiresInSeconds: refreshExpiresInSeconds,
      accessExpiresAt: readString('expires_at'),
      refreshExpiresAt: readString('refresh_expires_at'),
      role: readString('role'),
      permissions: rawPermissions is Map
          ? Map<String, dynamic>.from(rawPermissions)
          : null,
      profile: rawProfile is Map ? Map<String, dynamic>.from(rawProfile) : null,
      employee: rawEmployee is Map
          ? Map<String, dynamic>.from(rawEmployee)
          : null,
      user: rawUser is Map ? Map<String, dynamic>.from(rawUser) : null,
    );
  }
}
