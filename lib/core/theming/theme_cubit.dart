import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_theme_mode.dart';
import 'theme_service.dart';

class ThemeCubit extends Cubit<AppThemeMode> {
  ThemeCubit(this._service) : super(_service.read());

  final ThemeService _service;

  Offset? _transitionOffset;

  Future<void> setMode(AppThemeMode mode, {Offset? transitionOffset}) async {
    if (state == mode) return;

    _transitionOffset = transitionOffset;

    emit(mode);

    try {
      await _service.save(mode);
    } catch (_) {
      // In-memory theme state already updated; ignore transient storage errors.
    }
  }

  Future<void> cycleMode() => setMode(state.next);

  Offset? takeTransitionOffset() {
    final Offset? offset = _transitionOffset;
    _transitionOffset = null;
    return offset;
  }
}
