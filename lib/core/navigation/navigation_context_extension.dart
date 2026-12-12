import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

extension Navigation on BuildContext {
  Future<dynamic> pushNamed(
    String routeName, {
    Object? arguments,
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, dynamic> queryParameters = const <String, dynamic>{},
  }) {
    return GoRouter.of(this).pushNamed(
      routeName,
      pathParameters: pathParameters,
      queryParameters: queryParameters,
      extra: arguments,
    );
  }

  Future<dynamic> pushReplacementNamed(
    String routeName, {
    Object? arguments,
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, dynamic> queryParameters = const <String, dynamic>{},
  }) {
    return GoRouter.of(this).pushReplacementNamed(
      routeName,
      pathParameters: pathParameters,
      queryParameters: queryParameters,
      extra: arguments,
    );
  }

  void goNamed(
    String routeName, {
    Object? extra,
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, dynamic> queryParameters = const <String, dynamic>{},
  }) {
    GoRouter.of(this).goNamed(
      routeName,
      pathParameters: pathParameters,
      queryParameters: queryParameters,
      extra: extra,
    );
  }

  Future<dynamic> pushNamedAndRemoveUntil(
    String routeName, {
    Object? arguments,
    required RoutePredicate predicate,
  }) {
    GoRouter.of(this).goNamed(routeName, extra: arguments);
    return Future<void>.value();
  }

  void popUntil({required String routeName}) {
    final navigator = Navigator.of(this, rootNavigator: false);

    if (!navigator.canPop()) {
      return;
    }

    navigator.popUntil((route) => route.settings.name == routeName);
  }

  void pop([Object? result]) {
    if (canPop()) {
      Navigator.of(this).pop(result);
    }
  }

  bool canPop() => Navigator.of(this).canPop();
}
