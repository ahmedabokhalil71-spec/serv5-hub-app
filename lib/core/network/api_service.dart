import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/core/network/api_end_points.dart';
import 'package:serv5_hub/core/network/auth_session_manager.dart';
import 'package:serv5_hub/core/network/tocken_storage_service.dart';
import 'package:serv5_hub/core/utils/constants/storage_keys.dart';
import 'package:serv5_hub/core/utils/shared_prefrences_helper.dart';

enum _RefreshResultType {
  success,
  definitiveFailure,
  transientFailure,
  cancelledByLogout,
}

class _RefreshOutcome {
  const _RefreshOutcome._({required this.type, this.accessToken});

  const _RefreshOutcome.success(String token)
    : this._(type: _RefreshResultType.success, accessToken: token);

  const _RefreshOutcome.definitiveFailure()
    : this._(type: _RefreshResultType.definitiveFailure);

  const _RefreshOutcome.transientFailure()
    : this._(type: _RefreshResultType.transientFailure);

  const _RefreshOutcome.cancelledByLogout()
    : this._(type: _RefreshResultType.cancelledByLogout);

  final _RefreshResultType type;
  final String? accessToken;

  bool get isSuccess =>
      type == _RefreshResultType.success &&
      accessToken != null &&
      accessToken!.isNotEmpty;
}

class ApiService {
  ApiService._(
    this._prefsHelper, {
    TokenStorageService? tokenStorageService,
    this._sessionManager,
    this._customDio,
    this._customRefreshDio,
    this._enableLogger = true,
  }) : tokenService = tokenStorageService ?? TokenStorageService();

  late Dio dio;
  late Dio _refreshDio;
  final TokenStorageService tokenService;
  final SharedPrefsHelper _prefsHelper;
  AuthSessionManager? _sessionManager;
  final Dio? _customDio;
  final Dio? _customRefreshDio;
  final bool _enableLogger;

  Completer<_RefreshOutcome>? _refreshCompleter;

  static const String _retriedExtraKey = 'retried_after_refresh';
  static const String _proactiveRefreshFailedExtraKey =
      'proactive_refresh_failed_transiently';
  static const String skipAuthExtraKey = 'skip_auth';
  static const String skipAuthRefreshExtraKey = 'skip_auth_refresh';

  String get _baseUrlFromEnv => ApisEndpoints.baseUrl;

  void attachSessionManager(AuthSessionManager sessionManager) {
    _sessionManager = sessionManager;
  }

  static Future<ApiService> create(
    SharedPrefsHelper prefsHelper, {
    TokenStorageService? tokenStorageService,
    AuthSessionManager? sessionManager,
    Dio? customDio,
    Dio? customRefreshDio,
    bool enableLogger = true,
  }) async {
    final instance = ApiService._(
      prefsHelper,
      tokenStorageService: tokenStorageService,
      sessionManager: sessionManager,
      customDio: customDio,
      customRefreshDio: customRefreshDio,
      enableLogger: enableLogger,
    );
    await instance._initialize();
    return instance;
  }

  static bool _isPublicOrAuthEndpoint(String path) {
    final normalized = path.toLowerCase();
    const excludedPatterns = <String>[
      'v1/login',
      'auth/login',
      'v1/auth/register',
      'auth/register',
      'v1/auth/refresh',
      'auth/refresh',
      'v1/auth/forgot-password',
      'auth/forgot-password',
      'v1/auth/password-reset/send-otp',
      'v1/auth/password-reset/verify-otp',
      'auth/verify-otp',
      'v1/auth/reset-password',
      'auth/reset-password',
      'v1/auth/verify-email',
      'v1/auth/accept-invite',
      'v1/auth/social/',
    ];
    for (final pattern in excludedPatterns) {
      if (normalized.contains(pattern)) {
        return true;
      }
    }
    return false;
  }

  static const Duration _connectTimeout = Duration(seconds: 20);
  static const Duration _receiveTimeout = Duration(seconds: 30);
  static const Duration _sendTimeout = Duration(seconds: 20);

  Future<void> _initialize() async {
    dio =
        _customDio ??
        Dio(
          BaseOptions(
            baseUrl: _baseUrlFromEnv,
            connectTimeout: _connectTimeout,
            receiveTimeout: _receiveTimeout,
            sendTimeout: _sendTimeout,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        );

    _refreshDio =
        _customRefreshDio ??
        Dio(
          BaseOptions(
            baseUrl: _baseUrlFromEnv,
            connectTimeout: _connectTimeout,
            receiveTimeout: _receiveTimeout,
            sendTimeout: _sendTimeout,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final bool skipAuth = options.extra[skipAuthExtraKey] == true;
          final bool isPublicOrAuth = _isPublicOrAuthEndpoint(options.path);
          final bool hasExplicitAuth =
              options.headers.containsKey('Authorization') &&
              options.headers['Authorization'] != null &&
              options.headers['Authorization'].toString().trim().isNotEmpty;

          if (!skipAuth && !hasExplicitAuth && !isPublicOrAuth) {
            if (_sessionManager != null && !_sessionManager!.isInitialized) {
              await _sessionManager!.ensureInitialized();
            }

            // Once an initialized manager has invalidated the session, never
            // fall back to a possibly stale token still present in storage.
            if (_sessionManager == null || _sessionManager!.isAuthenticated) {
              if (_refreshCompleter != null &&
                  options.extra[skipAuthRefreshExtraKey] != true) {
                await _refreshCompleter!.future;
              }

              Future<String?> resolveToken() async {
                if (_sessionManager != null &&
                    _sessionManager!.isInitialized &&
                    !_sessionManager!.isAuthenticated) {
                  return null;
                }
                final String? sessionToken = _sessionManager?.accessToken
                    ?.trim();
                if (sessionToken != null &&
                    sessionToken.isNotEmpty &&
                    sessionToken != 'none') {
                  return sessionToken;
                }
                final String? diskToken = await tokenService.getAccessToken();
                final String? trimmedDisk = diskToken?.trim();
                if (trimmedDisk != null &&
                    trimmedDisk.isNotEmpty &&
                    trimmedDisk != 'none') {
                  return trimmedDisk;
                }
                return null;
              }

              String? savedToken = await resolveToken();

              final bool isExpired = await tokenService.isAccessTokenExpired();
              if ((savedToken == null || isExpired) &&
                  options.extra[skipAuthRefreshExtraKey] != true &&
                  (_sessionManager == null ||
                      _sessionManager!.isAuthenticated) &&
                  await tokenService.hasRefreshToken()) {
                final _RefreshOutcome outcome = await _coordinateTokenRefresh();
                if (outcome.isSuccess) {
                  savedToken = outcome.accessToken?.trim();
                } else {
                  if (outcome.type == _RefreshResultType.transientFailure) {
                    options.extra[_proactiveRefreshFailedExtraKey] = true;
                  }
                  savedToken = await resolveToken();
                }
              }

              if (savedToken != null &&
                  savedToken.isNotEmpty &&
                  savedToken != 'none') {
                options.headers['Authorization'] = 'Bearer $savedToken';
              }
            }
          }

          if (!options.headers.containsKey('X-Visitor-Token')) {
            final String? visitorToken = await tokenService.getVisitorToken();
            if (visitorToken != null && visitorToken.isNotEmpty) {
              options.headers['X-Visitor-Token'] = visitorToken;
            }
          }

          if (!options.headers.containsKey('Accept-Language') ||
              options.headers['Accept-Language'] == null) {
            final String langCode =
                _prefsHelper.getString(StorageKeys.locale) ?? 'en';
            options.headers['Accept-Language'] = langCode;
          }

          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          final int? statusCode = e.response?.statusCode;
          final RequestOptions requestOptions = e.requestOptions;
          final String? sentAuthHeader = requestOptions.headers['Authorization']
              ?.toString()
              .trim();
          final bool hadAuthHeader =
              sentAuthHeader != null && sentAuthHeader.isNotEmpty;

          if (statusCode != 401 ||
              !hadAuthHeader ||
              (_sessionManager != null &&
                  _sessionManager!.isInitialized &&
                  !_sessionManager!.isAuthenticated) ||
              requestOptions.extra[_retriedExtraKey] == true ||
              requestOptions.extra[_proactiveRefreshFailedExtraKey] == true ||
              requestOptions.extra[skipAuthRefreshExtraKey] == true ||
              _isPublicOrAuthEndpoint(requestOptions.path) ||
              requestOptions.data is Stream) {
            return handler.next(e);
          }

          final String sentToken =
              sentAuthHeader.toLowerCase().startsWith('bearer ')
              ? sentAuthHeader.substring(7).trim()
              : sentAuthHeader;

          if (_refreshCompleter == null) {
            final String? currentToken =
                _sessionManager?.accessToken ??
                await tokenService.getAccessToken();
            final bool isCurrentExpired = await tokenService
                .isAccessTokenExpired();
            if (currentToken != null &&
                currentToken.isNotEmpty &&
                currentToken != sentToken &&
                !isCurrentExpired) {
              try {
                final RequestOptions retryOptions = _prepareRetryOptions(
                  requestOptions,
                  currentToken,
                );
                final Response<dynamic> retryResponse = await dio
                    .fetch<dynamic>(retryOptions);
                return handler.resolve(retryResponse);
              } on DioException catch (retryError) {
                return handler.next(retryError);
              } catch (_) {
                return handler.next(e);
              }
            }
          }

          final _RefreshOutcome outcome = await _coordinateTokenRefresh();
          if (outcome.isSuccess) {
            try {
              final RequestOptions retryOptions = _prepareRetryOptions(
                requestOptions,
                outcome.accessToken!,
              );
              final Response<dynamic> retryResponse = await dio.fetch<dynamic>(
                retryOptions,
              );
              return handler.resolve(retryResponse);
            } on DioException catch (retryError) {
              return handler.next(retryError);
            } catch (_) {
              return handler.next(e);
            }
          }

          return handler.next(e);
        },
      ),
    );

    if (_enableLogger && kDebugMode) {
      final PrettyDioLogger logger = buildPrettyDioLogger();
      _attachLoggerOnce(dio, logger);
      if (!identical(dio, _refreshDio)) {
        _attachLoggerOnce(_refreshDio, logger);
      }
    }
  }

  static const List<String> _sensitiveLogKeys = <String>[
    'authorization',
    'x-visitor-token',
    'cookie',
    'set-cookie',
    'access_token',
    'refresh_token',
    'visitor_token',
    'token',
    'password',
    'password_confirmation',
    'current_password',
    'old_password',
    'new_password',
    'client_secret',
    'otp',
    'two_factor_code',
    'recovery_code',
    'email',
    'phone',
    'latitude',
    'longitude',
    'wifi_bssid',
    'wifi_ssid',
  ];

  static final RegExp _bearerTokenPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _tableSensitiveKeyValuePattern = RegExp(
    r'^(\s*╟\s*(?:' +
        _sensitiveLogKeys.map(RegExp.escape).join('|') +
        r')\s*:\s*)(.+)$',
    caseSensitive: false,
  );

  static final RegExp _jsonSensitiveKeyValuePattern = RegExp(
    r'("(?:access_token|refresh_token|visitor_token|token|password|password_confirmation|current_password|old_password|new_password|client_secret|otp|two_factor_code|recovery_code|email|phone|latitude|longitude|wifi_bssid|wifi_ssid)"\s*:\s*)("[^"]*"|[^\s,}]+)',
    caseSensitive: false,
  );

  static final RegExp _flatMapSensitiveKeyValuePattern = RegExp(
    r'(\b(?:access_token|refresh_token|visitor_token|token|password|password_confirmation|current_password|old_password|new_password|client_secret|otp|two_factor_code|recovery_code|email|phone|latitude|longitude|wifi_bssid|wifi_ssid)\s*:\s*)([^,}]+)',
    caseSensitive: false,
  );

  @visibleForTesting
  static String sanitizeLogLine(String line) {
    String sanitized = line.replaceAllMapped(
      _bearerTokenPattern,
      (_) => 'Bearer [REDACTED]',
    );
    sanitized = sanitized.replaceAllMapped(
      _tableSensitiveKeyValuePattern,
      (Match match) => '${match.group(1)}[REDACTED]',
    );
    sanitized = sanitized.replaceAllMapped(
      _jsonSensitiveKeyValuePattern,
      (Match match) => '${match.group(1)}"[REDACTED]"',
    );
    sanitized = sanitized.replaceAllMapped(
      _flatMapSensitiveKeyValuePattern,
      (Match match) => '${match.group(1)}[REDACTED]',
    );
    return sanitized;
  }

  @visibleForTesting
  static PrettyDioLogger buildPrettyDioLogger({
    void Function(Object object)? customLogPrint,
  }) {
    return PrettyDioLogger(
      request: true,
      requestHeader: true,
      requestBody: true,
      responseHeader: false,
      responseBody: true,
      error: true,
      compact: true,
      maxWidth: 90,
      enabled: kDebugMode,
      logPrint: (Object object) {
        final String sanitized = sanitizeLogLine(object.toString());
        if (customLogPrint != null) {
          customLogPrint(sanitized);
        } else {
          debugPrint(sanitized);
        }
      },
    );
  }

  static void _attachLoggerOnce(Dio targetDio, PrettyDioLogger logger) {
    targetDio.interceptors.removeWhere(
      (Interceptor interceptor) =>
          interceptor is PrettyDioLogger ||
          interceptor is LogInterceptor ||
          interceptor.runtimeType.toString().toLowerCase().contains('talker'),
    );
    targetDio.interceptors.add(logger);
  }

  static RequestOptions _prepareRetryOptions(
    RequestOptions original,
    String newAccessToken,
  ) {
    final Map<String, dynamic> updatedHeaders = Map<String, dynamic>.from(
      original.headers,
    )..['Authorization'] = 'Bearer $newAccessToken';
    final Map<String, dynamic> updatedExtra = Map<String, dynamic>.from(
      original.extra,
    )..[_retriedExtraKey] = true;

    return original.copyWith(
      headers: updatedHeaders,
      extra: updatedExtra,
      data: _cloneRequestData(original.data),
    );
  }

  static dynamic _cloneRequestData(dynamic data) {
    if (data is FormData) {
      final FormData cloned = FormData();
      cloned.fields.addAll(data.fields);
      for (final MapEntry<String, MultipartFile> fileEntry in data.files) {
        cloned.files.add(MapEntry(fileEntry.key, fileEntry.value.clone()));
      }
      return cloned;
    }
    return data;
  }

  Future<_RefreshOutcome> _coordinateTokenRefresh() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<_RefreshOutcome>();
    _refreshCompleter = completer;
    _sessionManager?.setRefreshing(true);

    try {
      final outcome = await _performTokenRefresh();
      completer.complete(outcome);
      return outcome;
    } catch (_) {
      const fallback = _RefreshOutcome.transientFailure();
      if (!completer.isCompleted) {
        completer.complete(fallback);
      }
      return fallback;
    } finally {
      _sessionManager?.setRefreshing(false);
      _refreshCompleter = null;
    }
  }

  Future<_RefreshOutcome> _performTokenRefresh() async {
    final int epochAtStart = _sessionManager?.sessionEpoch ?? 0;
    final String? refreshToken = await tokenService.getRefreshToken();

    if (refreshToken == null || refreshToken.trim().isEmpty) {
      await _handleDefinitiveRefreshFailure(epochAtStart);
      return const _RefreshOutcome.definitiveFailure();
    }

    try {
      final String langCode =
          _prefsHelper.getString(StorageKeys.locale) ?? 'en';
      final Response<dynamic> response = await _refreshDio.post<dynamic>(
        ApisEndpoints.refresh,
        data: <String, dynamic>{AuthApiKey.refreshToken: refreshToken},
        options: Options(
          headers: <String, dynamic>{
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Accept-Language': langCode,
          },
          extra: <String, dynamic>{
            skipAuthExtraKey: true,
            skipAuthRefreshExtraKey: true,
          },
        ),
      );

      if (_sessionManager != null &&
          (_sessionManager!.sessionEpoch != epochAtStart ||
              !_sessionManager!.isAuthenticated)) {
        return const _RefreshOutcome.cancelledByLogout();
      }

      final dynamic rawData = response.data;
      final Map<String, dynamic>? topMap = rawData is Map<String, dynamic>
          ? rawData
          : null;
      final Map<String, dynamic>? payload = topMap != null
          ? (topMap[AuthApiKey.data] is Map<String, dynamic>
                ? topMap[AuthApiKey.data] as Map<String, dynamic>
                : topMap)
          : null;

      if (payload == null) {
        await _handleDefinitiveRefreshFailure(epochAtStart);
        return const _RefreshOutcome.definitiveFailure();
      }

      final Map<String, dynamic>? tokensMap =
          payload['tokens'] is Map<String, dynamic>
          ? payload['tokens'] as Map<String, dynamic>
          : (topMap?['tokens'] is Map<String, dynamic>
                ? topMap!['tokens'] as Map<String, dynamic>
                : null);

      final String? newAccessToken =
          (payload[AuthApiKey.accessToken] ??
                  payload[AuthApiKey.token] ??
                  tokensMap?[AuthApiKey.accessToken] ??
                  tokensMap?[AuthApiKey.token] ??
                  topMap?[AuthApiKey.accessToken] ??
                  topMap?[AuthApiKey.token])
              ?.toString()
              .trim();

      final String? parsedRefreshToken =
          (payload[AuthApiKey.refreshToken] ??
                  tokensMap?[AuthApiKey.refreshToken] ??
                  topMap?[AuthApiKey.refreshToken])
              ?.toString()
              .trim();

      final String effectiveRefreshToken =
          (parsedRefreshToken != null && parsedRefreshToken.isNotEmpty)
          ? parsedRefreshToken
          : refreshToken;

      final int? expiresInSeconds = _parseInt(
        payload[AuthApiKey.expiresInSeconds] ??
            payload['expires_in'] ??
            tokensMap?[AuthApiKey.expiresInSeconds] ??
            tokensMap?['expires_in'] ??
            topMap?[AuthApiKey.expiresInSeconds],
      );
      final int? refreshExpiresInSeconds = _parseInt(
        payload[AuthApiKey.refreshExpiresInSeconds] ??
            payload['refresh_expires_in'] ??
            tokensMap?[AuthApiKey.refreshExpiresInSeconds] ??
            tokensMap?['refresh_expires_in'] ??
            topMap?[AuthApiKey.refreshExpiresInSeconds],
      );

      final String? rawAccessExpiresAt =
          (payload[AuthApiKey.expiresAt] ??
                  tokensMap?[AuthApiKey.expiresAt] ??
                  topMap?[AuthApiKey.expiresAt])
              ?.toString()
              .trim();
      final String? rawRefreshExpiresAt =
          (payload[AuthApiKey.refreshExpiresAt] ??
                  tokensMap?[AuthApiKey.refreshExpiresAt] ??
                  topMap?[AuthApiKey.refreshExpiresAt])
              ?.toString()
              .trim();

      final String? accessExpiresAt = TokenStorageService.resolveUtcExpiryIso(
        expiresAt: rawAccessExpiresAt,
        expiresInSeconds: expiresInSeconds,
      );
      final String? resolvedRefreshExpiresAt =
          TokenStorageService.resolveUtcExpiryIso(
            expiresAt: rawRefreshExpiresAt,
            expiresInSeconds: refreshExpiresInSeconds,
          ) ??
          rawRefreshExpiresAt;
      final String? existingRefreshExpiresAt =
          (parsedRefreshToken == null || parsedRefreshToken.isEmpty) &&
              (resolvedRefreshExpiresAt == null ||
                  resolvedRefreshExpiresAt.isEmpty)
          ? await tokenService.getRefreshExpiresAt()
          : null;
      final String? effectiveRefreshExpiresAt =
          resolvedRefreshExpiresAt ?? existingRefreshExpiresAt;

      final Map<String, dynamic>? userMap =
          payload[AuthApiKey.user] is Map<String, dynamic>
          ? payload[AuthApiKey.user] as Map<String, dynamic>
          : null;

      if (newAccessToken == null || newAccessToken.isEmpty) {
        await _handleDefinitiveRefreshFailure(epochAtStart);
        return const _RefreshOutcome.definitiveFailure();
      }

      if (_sessionManager != null) {
        final bool updated = await _sessionManager!.updateRefreshedTokens(
          expectedEpoch: epochAtStart,
          accessToken: newAccessToken,
          refreshToken: effectiveRefreshToken,
          accessExpiresAt: accessExpiresAt ?? rawAccessExpiresAt,
          refreshExpiresAt: effectiveRefreshExpiresAt,
          userJson: userMap,
        );
        if (!updated) {
          return const _RefreshOutcome.cancelledByLogout();
        }
      } else {
        await tokenService.saveTokens(
          accessToken: newAccessToken,
          refreshToken: effectiveRefreshToken,
          accessExpiresAt: accessExpiresAt ?? rawAccessExpiresAt,
          refreshExpiresAt: effectiveRefreshExpiresAt,
        );
      }

      return _RefreshOutcome.success(newAccessToken);
    } on DioException catch (e) {
      if (_isDefinitiveRefreshRejection(e)) {
        await _handleDefinitiveRefreshFailure(epochAtStart);
        return const _RefreshOutcome.definitiveFailure();
      }
      return const _RefreshOutcome.transientFailure();
    } catch (_) {
      return const _RefreshOutcome.transientFailure();
    }
  }

  static int? _parseInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw.toString().trim());
  }

  bool _isDefinitiveRefreshRejection(DioException e) {
    final int? statusCode = e.response?.statusCode;
    if (statusCode == 401 || statusCode == 403 || statusCode == 422) {
      return true;
    }
    final dynamic data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final dynamic error = data[AuthApiKey.error];
      if (error is Map<String, dynamic>) {
        final String? code = error[AuthApiKey.code]?.toString();
        if (code == 'invalid_refresh_token' || code == 'unauthenticated') {
          return true;
        }
      }
    }
    return false;
  }

  Future<void> _handleDefinitiveRefreshFailure(int epochAtStart) async {
    if (_sessionManager != null) {
      if (_sessionManager!.sessionEpoch == epochAtStart) {
        await _sessionManager!.clearSession(expired: true);
      }
    } else {
      await tokenService.clearTokens();
      await _prefsHelper.setBool(StorageKeys.isLoggedIn, false);
      await _prefsHelper.remove(StorageKeys.userRole);
      await _prefsHelper.remove(StorageKeys.cachedUser);
    }
  }

  Future<Either<Failure, dynamic>> _safeApiCall(
    Future<Response<dynamic>> Function() call,
  ) async {
    try {
      final response = await call();
      return Right(response.data);
    } on DioException catch (e) {
      return Left(ServerFailure.fromDioException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<Either<Failure, dynamic>> get({
    required String urlEndPoint,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _safeApiCall(
      () => dio.get<dynamic>(
        urlEndPoint,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Either<Failure, dynamic>> post({
    required String urlEndPoint,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _safeApiCall(
      () => dio.post<dynamic>(
        urlEndPoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Either<Failure, dynamic>> put({
    required String urlEndPoint,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _safeApiCall(
      () => dio.put<dynamic>(
        urlEndPoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Either<Failure, dynamic>> delete({
    required String urlEndPoint,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _safeApiCall(
      () => dio.delete<dynamic>(
        urlEndPoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Either<Failure, dynamic>> patch({
    required String urlEndPoint,
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _safeApiCall(
      () => dio.patch<dynamic>(
        urlEndPoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }
}
