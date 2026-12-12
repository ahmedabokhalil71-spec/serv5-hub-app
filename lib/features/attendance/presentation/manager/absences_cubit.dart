import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/failure/failures.dart';
import '../../../../core/network/auth_session_manager.dart';
import '../../domain/entities/absence_entity.dart';
import '../../domain/usecases/get_absences_usecase.dart';
import 'absences_state.dart';

class AbsencesCubit extends Cubit<AbsencesState> {
  AbsencesCubit({
    required this._getAbsencesUseCase,
    this._sessionManager,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(AbsencesState(date: (now ?? DateTime.now)()));

  static const int perPage = 15;
  final GetAbsencesUseCase _getAbsencesUseCase;
  final AuthSessionManager? _sessionManager;
  final DateTime Function() _now;
  bool _requestInFlight = false;
  int _filterGeneration = 0;

  bool get hasAdminAccess {
    final AuthSessionManager? session = _sessionManager;
    if (session == null) return true;
    return session.isAuthenticated &&
        AuthSessionManager.isAdminRole(session.userRole);
  }

  Future<void> load({required String languageCode, bool reset = true}) async {
    if (_requestInFlight) return;
    if (!reset && (!state.hasMore || state.isLoadingMore)) return;
    _requestInFlight = true;
    final int requestGeneration = _filterGeneration;
    final int page = reset ? 1 : state.currentPage + 1;
    emit(
      state.copyWith(
        isLoading: reset,
        isLoadingMore: !reset,
        absences: reset ? const <AbsenceEntity>[] : null,
        totalAbsences: reset ? 0 : null,
        currentPage: reset ? 1 : null,
        errorMessage: null,
        isUnauthorized: false,
        isForbidden: false,
        clearError: true,
      ),
    );
    try {
      final DateTime selectedDate = state.date ?? _now();
      final result = await _getAbsencesUseCase(
        date: _formatDate(selectedDate),
        branchId: state.branchId,
        page: page,
        perPage: perPage,
        languageCode: languageCode,
      );
      if (isClosed) return;
      if (requestGeneration != _filterGeneration) return;
      await result.fold<Future<void>>(
        (Failure failure) async {
          final bool unauthorized =
              failure.statusCode == 401 ||
              failure.errorCode == 'unauthenticated';
          final bool forbidden =
              failure.statusCode == 403 ||
              failure.errorCode?.toUpperCase() == 'FORBIDDEN';
          // Session invalidation on definitive refresh rejection is owned by
          // ApiService; do not destroy a valid local session on transient 401s.
          if (!isClosed) {
            emit(
              state.copyWith(
                isLoading: false,
                isLoadingMore: false,
                errorMessage: failure.errorMessage,
                isUnauthorized: unauthorized,
                isForbidden: forbidden,
              ),
            );
          }
        },
        (AbsencePageEntity data) async {
          emit(
            state.copyWith(
              absences: reset
                  ? data.absences
                  : <AbsenceEntity>[...state.absences, ...data.absences],
              totalAbsences: data.totalAbsences,
              currentPage: data.currentPage,
              lastPage: data.lastPage,
              isLoading: false,
              isLoadingMore: false,
              clearError: true,
            ),
          );
        },
      );
    } finally {
      _requestInFlight = false;
      if (!isClosed && requestGeneration != _filterGeneration) {
        unawaited(load(languageCode: languageCode));
      }
    }
  }

  Future<void> selectDate(DateTime date, {required String languageCode}) async {
    final DateTime selected = DateTime(date.year, date.month, date.day);
    final DateTime old = state.date ?? _now();
    if (selected.year == old.year &&
        selected.month == old.month &&
        selected.day == old.day) {
      return;
    }
    emit(
      state.copyWith(
        date: selected,
        absences: const <AbsenceEntity>[],
        totalAbsences: 0,
        currentPage: 1,
        lastPage: 1,
        clearError: true,
      ),
    );
    _filterGeneration++;
    await load(languageCode: languageCode);
  }

  Future<void> selectBranch(
    int branchId, {
    required String languageCode,
  }) async {
    if (branchId == state.branchId) return;
    emit(
      state.copyWith(
        branchId: branchId,
        absences: const <AbsenceEntity>[],
        totalAbsences: 0,
        currentPage: 1,
        lastPage: 1,
        clearError: true,
      ),
    );
    _filterGeneration++;
    await load(languageCode: languageCode);
  }

  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
