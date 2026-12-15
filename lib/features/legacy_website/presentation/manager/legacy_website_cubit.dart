import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'legacy_website_state.dart';

class LegacyWebsiteCubit extends Cubit<LegacyWebsiteState> {
  LegacyWebsiteCubit({
    WebViewController? controller,
    bool configureController = true,
  }) : _controller =
           controller ?? (configureController ? WebViewController() : null),
       super(const LegacyWebsiteState()) {
    if (configureController && _controller != null) {
      _activeControllers.add(_controller);
      _configureController();
    }
  }

  static const String allowedHost = 'sup.serv5.net';
  static const String websiteUrl =
      'https://sup.serv5.net/admin/timesheets/timekeeping';

  static const Set<String> _allowedSubframeBootstrapUrls = <String>{
    'about:blank',
    'about:srcdoc',
  };

  static const Set<String> _allowedCaptchaSubframeExactHosts = <String>{
    'recaptcha.google.com',
    'www.recaptcha.net',
    'recaptcha.net',
    'challenges.cloudflare.com',
  };

  static const Set<String> _allowedGoogleRecaptchaHosts = <String>{
    'www.google.com',
    'google.com',
    'www.gstatic.com',
    'gstatic.com',
  };

  static final Set<WebViewController> _activeControllers =
      <WebViewController>{};

  final WebViewController? _controller;
  bool _hasMainFrameError = false;

  WebViewController get controller => _controller!;

  /// Validates that [rawUrl] uses strictly `https` and targets [allowedHost]
  /// without relying on substring matching.
  static bool isAllowedNavigationUrl(String rawUrl) {
    final Uri? uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasAuthority) return false;
    return uri.scheme.toLowerCase() == 'https' &&
        uri.host.toLowerCase() == allowedHost;
  }

  /// Validates whether a subframe (iframe) navigation to [rawUrl] is permitted.
  ///
  /// Allows first-party [allowedHost] frames, standard iframe bootstrap URLs
  /// (`about:blank`, `about:srcdoc`), and HTTPS frames for supported CAPTCHA
  /// providers (Google reCAPTCHA, Cloudflare Turnstile/Challenge, hCaptcha).
  static bool isAllowedSubframeUrl(String rawUrl) {
    final String trimmed = rawUrl.trim();
    if (_allowedSubframeBootstrapUrls.contains(trimmed.toLowerCase())) {
      return true;
    }
    if (isAllowedNavigationUrl(trimmed)) return true;

    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasAuthority) return false;
    if (uri.scheme.toLowerCase() != 'https') return false;

    final String host = uri.host.toLowerCase();
    if (_allowedCaptchaSubframeExactHosts.contains(host)) {
      return true;
    }
    if (_allowedGoogleRecaptchaHosts.contains(host)) {
      final String normalizedPath = uri.normalizePath().path.toLowerCase();
      return normalizedPath == '/recaptcha' ||
          normalizedPath.startsWith('/recaptcha/');
    }
    if (host == 'hcaptcha.com' || host.endsWith('.hcaptcha.com')) {
      return true;
    }
    return false;
  }

  /// Validates a WebView [NavigationRequest], enforcing [isAllowedNavigationUrl]
  /// on main-frame navigations while permitting trusted CAPTCHA subframes.
  static bool isAllowedNavigationRequest(NavigationRequest request) {
    if (request.isMainFrame) {
      return isAllowedNavigationUrl(request.url);
    }
    return isAllowedSubframeUrl(request.url);
  }

  /// Clears WebView local storage and HTTP disk cache across any active
  /// controllers as well as a platform controller instance.
  static Future<void> clearWebStorageAndCache() async {
    final List<WebViewController> controllers = List<WebViewController>.from(
      _activeControllers,
    );
    for (final WebViewController active in controllers) {
      await _clearControllerStorageSafely(active);
    }
    if (controllers.isEmpty) {
      try {
        final WebViewController tempController = WebViewController();
        await _clearControllerStorageSafely(tempController);
      } catch (_) {
        // Ignore when no platform WebView implementation is registered (e.g. unit tests).
      }
    }
  }

  static Future<void> _clearControllerStorageSafely(
    WebViewController target,
  ) async {
    try {
      await target.clearLocalStorage();
    } catch (_) {}
    try {
      await target.clearCache();
    } catch (_) {}
  }

  void _configureController() {
    final WebViewController controller = _controller!;
    if (controller.platform case final AndroidWebViewController android) {
      if (WebViewCookieManager().platform
          case final AndroidWebViewCookieManager cookieManager) {
        unawaited(cookieManager.setAcceptThirdPartyCookies(android, true));
      }
    }

    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            if (isAllowedNavigationRequest(request)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (String url) {
            _hasMainFrameError = false;
            if (!isClosed) {
              emit(
                state.copyWith(
                  status: LegacyWebsiteStatus.loading,
                  progress: 0,
                  clearErrorMessage: true,
                ),
              );
            }
          },
          onProgress: (int progress) {
            if (!isClosed) {
              emit(state.copyWith(progress: progress));
            }
          },
          onPageFinished: (String url) => unawaited(_syncPageState()),
          onWebResourceError: (WebResourceError error) {
            if (!isClosed && (error.isForMainFrame ?? false)) {
              _hasMainFrameError = true;
              _emitFailure(error.description);
            }
          },
        ),
      );
  }

  Future<void> load() async {
    if (isClosed) return;
    _hasMainFrameError = false;
    emit(
      state.copyWith(
        status: LegacyWebsiteStatus.loading,
        progress: 0,
        canGoBack: false,
        clearErrorMessage: true,
      ),
    );
    try {
      await _controller?.loadRequest(Uri.parse(websiteUrl));
    } on PlatformException catch (error) {
      _hasMainFrameError = true;
      _emitFailure(error.message ?? error.code);
    }
  }

  Future<bool> goBackIfPossible() async {
    if (isClosed || _controller == null) return false;
    try {
      if (!await _controller.canGoBack()) return false;
      _hasMainFrameError = false;
      await _controller.goBack();
      if (!isClosed) {
        emit(state.copyWith(canGoBack: await _controller.canGoBack()));
      }
      return true;
    } on PlatformException catch (error) {
      _emitFailure(error.message ?? error.code);
      return false;
    }
  }

  Future<void> _syncPageState() async {
    if (isClosed || _hasMainFrameError || _controller == null) return;
    try {
      final bool canGoBack = await _controller.canGoBack();
      if (!isClosed && !_hasMainFrameError) {
        emit(
          state.copyWith(
            status: LegacyWebsiteStatus.loaded,
            progress: 100,
            canGoBack: canGoBack,
            clearErrorMessage: true,
          ),
        );
      }
    } on PlatformException catch (error) {
      _emitFailure(error.message ?? error.code);
    }
  }

  @visibleForTesting
  void handleMainFrameErrorForTesting(String description) {
    _hasMainFrameError = true;
    _emitFailure(description);
  }

  @visibleForTesting
  Future<void> handlePageFinishedForTesting() => _syncPageState();

  @visibleForTesting
  void handlePageStartedForTesting() {
    _hasMainFrameError = false;
    if (!isClosed) {
      emit(
        state.copyWith(
          status: LegacyWebsiteStatus.loading,
          progress: 0,
          clearErrorMessage: true,
        ),
      );
    }
  }

  void _emitFailure(String message) {
    if (!isClosed) {
      emit(
        state.copyWith(
          status: LegacyWebsiteStatus.failure,
          progress: 100,
          errorMessage: message,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    if (_controller != null) {
      _activeControllers.remove(_controller);
    }
    return super.close();
  }
}
