import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
    _controller!
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            if (isAllowedNavigationUrl(request.url)) {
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
