import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/constants/storage_keys.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';
import 'package:serv5_hub/features/legacy_website/presentation/manager/legacy_website_cubit.dart';
import 'package:serv5_hub/features/notifications/presentation/manager/notification_store.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Centralized Authentication Session Manager.
///
/// Coordinates:
/// 1. Secure token storage ([TokenStorageService])
/// 2. Persisted login state & cached user profile ([SharedPrefsHelper])
/// 3. Session epoch tracking to prevent race conditions when a token refresh
///    completes after an explicit logout or session invalidation.
/// 4. Reactive listener notifications ([ChangeNotifier]) for router guards and UI.
///
/// The persisted boolean flag (`isLoggedIn`) is NEVER treated as sufficient proof
/// of a valid session on its own; credentials in secure storage are validated
/// on restoration.
class AuthSessionManager extends ChangeNotifier {
  final TokenStorageService _tokenStorage;
  final SharedPrefsHelper _prefsHelper;
  final Future<void> Function()? _clearWebViewCookies;

  bool _isInitialized = false;
  Future<bool>? _initializationFuture;
  bool _isAuthenticated = false;
  bool _sessionExpired = false;
  bool _isRefreshing = false;
  String? _accessToken;
  String? _userRole;
  Map<String, dynamic>? _cachedUserJson;

  /// Monotonically increasing epoch counter incremented on every session
  /// state transition (login, logout, session invalidation).
  /// Used by the refresh interceptor to discard late token refresh responses
  /// that started before a logout occurred.
  int _sessionEpoch = 0;

  AuthSessionManager._(
    this._tokenStorage,
    this._prefsHelper, {
    this._clearWebViewCookies,
  });

  factory AuthSessionManager({
    required TokenStorageService tokenStorage,
    required SharedPrefsHelper prefsHelper,
    Future<void> Function()? clearWebViewCookies,
  }) => AuthSessionManager._(
    tokenStorage,
    prefsHelper,
    clearWebViewCookies: clearWebViewCookies,
  );

  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _isAuthenticated;
  bool get isGuest => !_isAuthenticated;
  bool get sessionExpired => _sessionExpired;
  bool get isRefreshing => _isRefreshing;
  String? get accessToken => _accessToken;
  String? get userRole => _userRole;
  bool get isAdmin => isAdminRole(_userRole);
  bool get isSuperAdmin => isSuperAdminRole(_userRole);
  Map<String, dynamic>? get cachedUserJson => _cachedUserJson;
  int get sessionEpoch => _sessionEpoch;

  static bool isAdminRole(String? role) {
    final String? normalized = role?.trim().toLowerCase();
    return normalized == 'admin' || normalized == 'super_admin';
  }

  static bool isSuperAdminRole(String? role) =>
      role?.trim().toLowerCase() == 'super_admin';

  /// Evaluates a boolean permission flag from the cached user payload while
  /// rejecting unauthenticated initialized sessions.
  bool hasPermission(String permissionKey) {
    if (_isInitialized && !_isAuthenticated) return false;
    final Map<String, dynamic>? root = _cachedUserJson;
    if (root == null) return false;
    final Map<String, dynamic>? dataMap = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : null;
    final Map<String, dynamic>? userMap = dataMap?['user'] is Map
        ? Map<String, dynamic>.from(dataMap!['user'] as Map)
        : (root['user'] is Map
              ? Map<String, dynamic>.from(root['user'] as Map)
              : null);
    for (final Map<String, dynamic>? candidate in <Map<String, dynamic>?>[
      root,
      dataMap,
      userMap,
    ]) {
      final dynamic perms = candidate?['permissions'];
      if (perms is Map && perms[permissionKey] == true) {
        return true;
      }
    }
    return false;
  }

  /// Whether the user explicitly chose to continue as a guest and has not
  /// left that mode yet.
  ///
  /// This is purely a local navigation preference: a guest has no access or
  /// refresh token, is never reported by [isAuthenticated], and the flag is
  /// dropped as soon as a real session is persisted or cleared.
  bool get isGuestSession =>
      !_isAuthenticated &&
      (_prefsHelper.getBool(StorageKeys.isGuestSession) ?? false);

  /// Remembers that the user continued as a guest so the app restores the
  /// guest Home experience after a restart.
  Future<void> startGuestSession() async {
    await _prefsHelper.setBool(StorageKeys.isGuestSession, true);
  }

  /// Leaves guest mode (e.g. the user explicitly chose to sign in).
  Future<void> endGuestSession() async {
    await _prefsHelper.remove(StorageKeys.isGuestSession);
  }

  /// Marks whether a token refresh is currently in flight so router guards
  /// never redirect the user to Login before the refresh completes.
  void setRefreshing(bool value) {
    _isRefreshing = value;
  }

  /// Ensures authentication/session initialization has completed before
  /// protected requests read credentials.
  Future<bool> ensureInitialized() {
    if (_isInitialized) {
      return Future<bool>.value(_isAuthenticated);
    }
    if (_initializationFuture != null) {
      return _initializationFuture!;
    }
    final bool persistedFlag =
        _prefsHelper.getBool(StorageKeys.isLoggedIn) ?? false;
    if (persistedFlag) {
      return restoreAndValidateSession();
    }
    _isInitialized = true;
    return Future<bool>.value(_isAuthenticated);
  }

  /// Extracts the effective role from a backend user JSON map.
  static String? extractRoleFromUserJson(Map<String, dynamic>? userJson) {
    if (userJson == null) return null;
    final Map<String, dynamic>? dataMap = userJson['data'] is Map
        ? Map<String, dynamic>.from(userJson['data'] as Map)
        : null;
    final Map<String, dynamic>? nestedUser = dataMap?['user'] is Map
        ? Map<String, dynamic>.from(dataMap!['user'] as Map)
        : (userJson['user'] is Map
              ? Map<String, dynamic>.from(userJson['user'] as Map)
              : null);

    final List<Map<String, dynamic>> candidates = <Map<String, dynamic>>[
      ?dataMap,
      userJson,
      ?nestedUser,
    ];

    for (final Map<String, dynamic> source in candidates) {
      final String? directRole = source['role']?.toString().trim();
      if (directRole != null && directRole.isNotEmpty) {
        return directRole.toLowerCase();
      }
      final dynamic rawRoles = source['roles'];
      if (rawRoles is List && rawRoles.isNotEmpty) {
        final firstRole = rawRoles.first?.toString().trim();
        if (firstRole != null && firstRole.isNotEmpty) {
          return firstRole.toLowerCase();
        }
      }
      final String? type = source['type']?.toString().trim().toLowerCase();
      if (type != null && type.isNotEmpty) return type;
    }
    return null;
  }

  /// Clears the one-shot [sessionExpired] redirect flag after the router
  /// has handled redirecting the user to Login.
  void acknowledgeSessionExpired() {
    _sessionExpired = false;
  }

  /// Restores and validates the session when the app starts.
  ///
  /// Checks both the persisted boolean flag in SharedPreferences AND the actual
  /// presence/validity of credentials in secure storage. If the boolean flag is
  /// true but tokens are missing or expired beyond refresh, cleans up the stale
  /// session state and returns `false`.
  Future<bool> restoreAndValidateSession() {
    final future = _performRestoreAndValidateSession();
    _initializationFuture = future;
    return future;
  }

  Future<bool> _performRestoreAndValidateSession() async {
    try {
      final bool persistedFlag =
          _prefsHelper.getBool(StorageKeys.isLoggedIn) ?? false;
      final bool hasValidTokens = await _tokenStorage
          .hasValidSessionCredentials();

      if (!persistedFlag || !hasValidTokens) {
        if (persistedFlag || hasValidTokens) {
          await clearSession(expired: false);
        }
        _isAuthenticated = false;
        _accessToken = null;
        _userRole = null;
        _cachedUserJson = null;
        _isInitialized = true;
        notifyListeners();
        return false;
      }

      _accessToken = await _tokenStorage.getAccessToken();
      await _tokenStorage.getRefreshToken();
      _cachedUserJson = _decodeUserJson(_prefsHelper.getUserJson());
      String? storedRole = _prefsHelper.getString(StorageKeys.userRole)?.trim();
      if ((storedRole == null || storedRole.isEmpty) &&
          _cachedUserJson != null) {
        storedRole = extractRoleFromUserJson(_cachedUserJson);
        if (storedRole != null && storedRole.isNotEmpty) {
          await _prefsHelper.setString(StorageKeys.userRole, storedRole);
        }
      }
      _userRole = storedRole;
      _isAuthenticated = true;
      _sessionExpired = false;
      _isInitialized = true;
      notifyListeners();
      return true;
    } finally {
      _initializationFuture = null;
    }
  }

  /// Persists a newly authenticated session atomically across secure storage
  /// and SharedPreferences.
  Future<void> persistAuthenticatedSession({
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
    String? userRole,
    Map<String, dynamic>? userJson,
  }) async {
    _sessionEpoch++;
    _sessionExpired = false;
    _accessToken = accessToken.trim();

    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      accessExpiresAt: accessExpiresAt,
      refreshExpiresAt: refreshExpiresAt,
    );

    await _prefsHelper.setBool(StorageKeys.isLoggedIn, true);
    await _prefsHelper.remove(StorageKeys.isGuestSession);

    final String? resolvedRole =
        (userRole != null && userRole.trim().isNotEmpty)
        ? userRole.trim().toLowerCase()
        : extractRoleFromUserJson(userJson);

    if (resolvedRole != null && resolvedRole.isNotEmpty) {
      _userRole = resolvedRole;
      await _prefsHelper.setString(StorageKeys.userRole, _userRole!);
    }

    if (userJson != null) {
      _cachedUserJson = Map<String, dynamic>.from(userJson);
      await _prefsHelper.saveUserJson(jsonEncode(_cachedUserJson));
    }

    _isAuthenticated = true;
    _isInitialized = true;
    notifyListeners();
  }

  /// Updates tokens after a successful token refresh ONLY if the [expectedEpoch]
  /// matches the current [_sessionEpoch] (preventing a late refresh response from
  /// re-authenticating a user who just logged out).
  Future<bool> updateRefreshedTokens({
    required int expectedEpoch,
    required String accessToken,
    String? refreshToken,
    String? accessExpiresAt,
    String? refreshExpiresAt,
    Map<String, dynamic>? userJson,
  }) async {
    if (expectedEpoch != _sessionEpoch || !_isAuthenticated) {
      return false;
    }

    _accessToken = accessToken.trim();

    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      accessExpiresAt: accessExpiresAt,
      refreshExpiresAt: refreshExpiresAt,
    );

    if (userJson != null) {
      final String? previousRole = _userRole;
      final Map<String, dynamic> incoming = Map<String, dynamic>.from(userJson);
      if (_cachedUserJson != null &&
          !incoming.containsKey('profile') &&
          !incoming.containsKey('data')) {
        _cachedUserJson = <String, dynamic>{
          ..._cachedUserJson!,
          ...incoming,
          if (_cachedUserJson!['user'] is Map && !incoming.containsKey('user'))
            'user': <String, dynamic>{
              ...Map<String, dynamic>.from(_cachedUserJson!['user'] as Map),
              ...incoming,
            },
        };
      } else {
        _cachedUserJson = incoming;
      }
      await _prefsHelper.saveUserJson(jsonEncode(_cachedUserJson));
      final String? refreshedRole = extractRoleFromUserJson(_cachedUserJson);
      if (refreshedRole != null && refreshedRole.isNotEmpty) {
        _userRole = refreshedRole;
        await _prefsHelper.setString(StorageKeys.userRole, _userRole!);
      }
      if (_userRole != previousRole) {
        notifyListeners();
      }
    }

    return true;
  }

  /// Updates the cached user profile in SharedPreferences and in-memory state.
  ///
  /// Only notifies listeners when [notify] is `true` or when the user's role
  /// actually changes, preventing profile-cache writes from re-triggering
  /// session listeners in an infinite loop.
  Future<bool> updateCachedUser({
    required Map<String, dynamic> userJson,
    String? userRole,
    bool notify = false,
    int? expectedEpoch,
  }) async {
    if ((expectedEpoch != null && expectedEpoch != _sessionEpoch) ||
        (_isInitialized && !_isAuthenticated)) {
      return false;
    }
    final int epochBeforeWrite = _sessionEpoch;
    final String? previousRole = _userRole;
    final Map<String, dynamic> nextUserJson = Map<String, dynamic>.from(
      userJson,
    );
    await _prefsHelper.saveUserJson(jsonEncode(nextUserJson));
    if (epochBeforeWrite != _sessionEpoch ||
        (_isInitialized && !_isAuthenticated)) {
      await _prefsHelper.remove(StorageKeys.cachedUser);
      return false;
    }
    _cachedUserJson = nextUserJson;
    final String? resolvedRole =
        (userRole != null && userRole.trim().isNotEmpty)
        ? userRole.trim().toLowerCase()
        : extractRoleFromUserJson(_cachedUserJson);
    if (resolvedRole != null && resolvedRole.isNotEmpty) {
      _userRole = resolvedRole;
      await _prefsHelper.setString(StorageKeys.userRole, _userRole!);
    }
    if (notify || _userRole != previousRole) {
      notifyListeners();
    }
    return true;
  }

  /// Clears all authentication tokens, cached user data, and login state flags.
  Future<void> clearSession({bool expired = false}) async {
    _sessionEpoch++;
    _isRefreshing = false;
    _isAuthenticated = false;
    _sessionExpired = expired;
    _accessToken = null;
    _userRole = null;
    _cachedUserJson = null;
    _isInitialized = true;

    Object? firstError;
    StackTrace? firstStackTrace;

    Future<void> attemptCleanup(Future<void> Function() cleanup) async {
      try {
        await cleanup();
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }

    await attemptCleanup(_tokenStorage.clearTokens);
    await attemptCleanup(_clearCookiesSafely);
    await attemptCleanup(LegacyWebsiteCubit.clearWebStorageAndCache);
    NotificationStore.reset();
    await attemptCleanup(
      () => _prefsHelper.setBool(StorageKeys.isLoggedIn, false),
    );
    await attemptCleanup(() => _prefsHelper.remove(StorageKeys.userRole));
    await attemptCleanup(() => _prefsHelper.remove(StorageKeys.cachedUser));
    await attemptCleanup(() => _prefsHelper.remove(StorageKeys.isGuestSession));

    // Notify routing/UI even when one or more persistent cleanup operations fail.
    notifyListeners();

    if (firstError != null) {
      Error.throwWithStackTrace(firstError!, firstStackTrace!);
    }
  }

  Future<void> _clearCookiesSafely() async {
    if (_clearWebViewCookies != null) {
      await _clearWebViewCookies();
      return;
    }
    try {
      await WebViewCookieManager().clearCookies();
    } catch (_) {
      // Ignore in environments without a platform WebView implementation (e.g. unit tests).
    }
  }

  Map<String, dynamic>? _decodeUserJson(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Ignore malformed cached user JSON.
    }
    return null;
  }
}
