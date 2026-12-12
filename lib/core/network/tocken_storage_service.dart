import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorageService {
  TokenStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String? _cachedAccessToken;
  String? _cachedRefreshToken;
  String? _cachedAccessExpiresAt;
  String? _cachedRefreshExpiresAt;
  String? _cachedVisitorToken;
  String? _cachedDeviceId;

  static const String _accessTokenKey = 'auth_token';
  static const String _refreshTokenKey = 'auth_refresh_token';
  static const String _accessExpiresAtKey = 'auth_access_expires_at';
  static const String _refreshExpiresAtKey = 'auth_refresh_expires_at';
  static const String _visitorTokenKey = 'auth_visitor_token';
  static const String _deviceIdKey = 'installation_device_id';

  /// Parses an expiry timestamp string from the backend into a UTC [DateTime].
  ///
  /// The backend returns UTC timestamps in `"YYYY-MM-DD HH:mm:ss"` format
  /// without a trailing `'Z'`. `DateTime.tryParse` in Dart interprets strings
  /// without a timezone offset as local device time, which shifts expiry checks
  /// by the device's timezone offset. This method normalizes timezone-naive
  /// backend timestamps to UTC before parsing.
  static DateTime? parseBackendUtc(String? raw) {
    if (raw == null) return null;
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final String normalizedIso = trimmed.contains(' ') && !trimmed.contains('T')
        ? trimmed.replaceFirst(' ', 'T')
        : trimmed;

    final bool hasTimezoneOffset =
        normalizedIso.endsWith('Z') ||
        normalizedIso.endsWith('z') ||
        RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(normalizedIso);

    final String utcString = hasTimezoneOffset
        ? normalizedIso
        : '${normalizedIso}Z';

    return DateTime.tryParse(utcString)?.toUtc();
  }

  /// Resolves a normalized UTC ISO-8601 expiry timestamp from either an explicit
  /// [expiresAt] string or a relative [expiresInSeconds] duration.
  static String? resolveUtcExpiryIso({
    String? expiresAt,
    int? expiresInSeconds,
    DateTime? nowUtc,
  }) {
    final DateTime? parsed = parseBackendUtc(expiresAt);
    if (parsed != null) {
      return parsed.toIso8601String();
    }
    if (expiresInSeconds != null && expiresInSeconds > 0) {
      final DateTime base = (nowUtc ?? DateTime.now()).toUtc();
      return base.add(Duration(seconds: expiresInSeconds)).toIso8601String();
    }
    return null;
  }

  AndroidOptions _getAndroidOptions() =>
      const AndroidOptions(resetOnError: true);

  IOSOptions _getIOSOptions() =>
      const IOSOptions(accessibility: KeychainAccessibility.first_unlock);

  Future<void> _write(String key, String value) async {
    await _storage.write(
      key: key,
      value: value,
      aOptions: _getAndroidOptions(),
      iOptions: _getIOSOptions(),
    );
  }

  Future<String?> _read(String key) async {
    try {
      final value = await _storage.read(
        key: key,
        aOptions: _getAndroidOptions(),
        iOptions: _getIOSOptions(),
      );
      if (value == null) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  Future<void> _delete(String key) async {
    try {
      await _storage.delete(
        key: key,
        aOptions: _getAndroidOptions(),
        iOptions: _getIOSOptions(),
      );
    } catch (_) {}
  }

  Future<void> saveToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      await deleteToken();
      return;
    }
    await _write(_accessTokenKey, trimmed);
    _cachedAccessToken = trimmed;
  }

  Future<String?> getToken() async {
    if (_cachedAccessToken != null && _cachedAccessToken!.isNotEmpty) {
      return _cachedAccessToken;
    }
    final stored = await _read(_accessTokenKey);
    _cachedAccessToken = stored;
    return stored;
  }

  Future<String?> getAccessToken() => getToken();

  Future<void> deleteToken() async {
    _cachedAccessToken = null;
    _cachedAccessExpiresAt = null;
    await _delete(_accessTokenKey);
    await _delete(_accessExpiresAtKey);
  }

  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> saveRefreshToken(String refreshToken) async {
    final trimmed = refreshToken.trim();
    if (trimmed.isEmpty) {
      await deleteRefreshToken();
      return;
    }
    await _write(_refreshTokenKey, trimmed);
    _cachedRefreshToken = trimmed;
  }

  Future<String?> getRefreshToken() async {
    if (_cachedRefreshToken != null && _cachedRefreshToken!.isNotEmpty) {
      return _cachedRefreshToken;
    }
    final stored = await _read(_refreshTokenKey);
    _cachedRefreshToken = stored;
    return stored;
  }

  Future<void> deleteRefreshToken() async {
    _cachedRefreshToken = null;
    _cachedRefreshExpiresAt = null;
    await _delete(_refreshTokenKey);
    await _delete(_refreshExpiresAtKey);
  }

  Future<bool> hasRefreshToken() async {
    final token = await getRefreshToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
  }) async {
    await saveToken(accessToken);
    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      await saveRefreshToken(refreshToken);
    } else {
      await deleteRefreshToken();
    }
    if (accessExpiresAt != null && accessExpiresAt.trim().isNotEmpty) {
      final String normalized =
          parseBackendUtc(accessExpiresAt)?.toIso8601String() ??
          accessExpiresAt.trim();
      await _write(_accessExpiresAtKey, normalized);
      _cachedAccessExpiresAt = normalized;
    } else {
      _cachedAccessExpiresAt = null;
      await _delete(_accessExpiresAtKey);
    }
    if (refreshExpiresAt != null && refreshExpiresAt.trim().isNotEmpty) {
      final String normalized =
          parseBackendUtc(refreshExpiresAt)?.toIso8601String() ??
          refreshExpiresAt.trim();
      await _write(_refreshExpiresAtKey, normalized);
      _cachedRefreshExpiresAt = normalized;
    } else if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      _cachedRefreshExpiresAt = null;
      await _delete(_refreshExpiresAtKey);
    }
  }

  Future<String?> getAccessExpiresAt() async {
    if (_cachedAccessExpiresAt != null && _cachedAccessExpiresAt!.isNotEmpty) {
      return _cachedAccessExpiresAt;
    }
    final stored = await _read(_accessExpiresAtKey);
    _cachedAccessExpiresAt = stored;
    return stored;
  }

  Future<String?> getRefreshExpiresAt() async {
    if (_cachedRefreshExpiresAt != null &&
        _cachedRefreshExpiresAt!.isNotEmpty) {
      return _cachedRefreshExpiresAt;
    }
    final stored = await _read(_refreshExpiresAtKey);
    _cachedRefreshExpiresAt = stored;
    return stored;
  }

  Future<bool> isAccessTokenExpired({
    Duration clockSkew = const Duration(seconds: 15),
  }) async {
    final expiresAt = await getAccessExpiresAt();
    if (expiresAt == null || expiresAt.isEmpty) {
      return false;
    }
    final parsed = parseBackendUtc(expiresAt);
    if (parsed == null) {
      return false;
    }
    return parsed.isBefore(DateTime.now().toUtc().add(clockSkew));
  }

  Future<bool> isRefreshTokenExpired() async {
    final refreshExpiresAt = await getRefreshExpiresAt();
    if (refreshExpiresAt == null || refreshExpiresAt.isEmpty) {
      return false;
    }
    final parsed = parseBackendUtc(refreshExpiresAt);
    if (parsed == null) {
      return false;
    }
    return parsed.isBefore(DateTime.now().toUtc());
  }

  Future<void> saveVisitorToken(String visitorToken) async {
    final trimmed = visitorToken.trim();
    if (trimmed.isEmpty) return;
    _cachedVisitorToken = trimmed;
    await _write(_visitorTokenKey, trimmed);
  }

  Future<String?> getVisitorToken() async {
    if (_cachedVisitorToken != null && _cachedVisitorToken!.isNotEmpty) {
      return _cachedVisitorToken;
    }
    final stored = await _read(_visitorTokenKey);
    _cachedVisitorToken = stored;
    return stored;
  }

  Future<String?> getDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId;
    }
    final String? stored = await _read(_deviceIdKey);
    _cachedDeviceId = stored;
    return stored;
  }

  Future<void> saveDeviceId(String deviceId) async {
    final String trimmed = deviceId.trim();
    if (trimmed.isEmpty) return;
    _cachedDeviceId = trimmed;
    try {
      await _write(_deviceIdKey, trimmed);
    } catch (_) {
      // Ignore in test environments without a platform secure-storage channel.
    }
  }

  Future<void> clearTokens() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    _cachedAccessExpiresAt = null;
    _cachedRefreshExpiresAt = null;
    await Future.wait([
      _delete(_accessTokenKey),
      _delete(_refreshTokenKey),
      _delete(_accessExpiresAtKey),
      _delete(_refreshExpiresAtKey),
    ]);
  }

  Future<bool> hasValidSessionCredentials() async {
    final accessToken = await getAccessToken();
    final refreshToken = await getRefreshToken();
    final bool hasAccess = accessToken != null && accessToken.isNotEmpty;
    final bool hasRefresh = refreshToken != null && refreshToken.isNotEmpty;
    if (!hasAccess && !hasRefresh) {
      return false;
    }

    if (hasRefresh) {
      if (await isRefreshTokenExpired()) {
        return false;
      }
      return true;
    }

    if (await isAccessTokenExpired(clockSkew: Duration.zero)) {
      return false;
    }

    return true;
  }
}
