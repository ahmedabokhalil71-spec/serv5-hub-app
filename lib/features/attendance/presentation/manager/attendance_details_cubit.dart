import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/failure/failures.dart';
import '../../domain/entities/attendance_history_entity.dart';
import '../../domain/usecases/get_attendance_history_usecase.dart';
import 'attendance_details_state.dart';

class AttendanceDetailsCubit extends Cubit<AttendanceDetailsState> {
  AttendanceDetailsCubit({
    required AttendanceDetailsState initialState,
    required this.getAttendanceHistoryUseCase,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _baseWorkingDuration = initialState.workingDuration,
       _startedAt = (now ?? DateTime.now)(),
       super(initialState) {
    if (state.isCheckedIn && state.checkInTime != null) {
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        final Duration baseDuration = _baseWorkingDuration > Duration.zero
            ? _baseWorkingDuration
            : _startedAt.difference(state.checkInTime!);
        final Duration safeBase = baseDuration.isNegative
            ? Duration.zero
            : baseDuration;
        final Duration delta = _now().difference(_startedAt);
        final Duration elapsed =
            safeBase + (delta.isNegative ? Duration.zero : delta);
        if (!isClosed) {
          emit(state.copyWith(workingDuration: elapsed));
        }
      });
    }
  }

  final GetAttendanceHistoryUseCase getAttendanceHistoryUseCase;
  final DateTime Function() _now;
  final Duration _baseWorkingDuration;
  final DateTime _startedAt;
  Timer? _durationTimer;
  int _historyRequestId = 0;

  void selectHistory(bool showHistory, {String? languageCode}) {
    emit(state.copyWith(showHistory: showHistory));
    if (showHistory &&
        !state.hasLoadedHistory &&
        !state.isHistoryLoading &&
        languageCode != null) {
      unawaited(loadHistory(languageCode: languageCode));
    }
  }

  Future<void> loadHistory({required String languageCode}) async {
    final int requestId = ++_historyRequestId;
    emit(
      state.copyWith(isHistoryLoading: true, clearHistoryErrorMessage: true),
    );

    try {
      final result = await getAttendanceHistoryUseCase(
        month: state.selectedHistoryMonth,
        from: state.historyFromDate,
        to: state.historyToDate,
        status: state.selectedHistoryStatus,
        languageCode: languageCode,
      );
      if (isClosed || requestId != _historyRequestId) return;
      result.fold(
        (Failure failure) {
          emit(
            state.copyWith(
              isHistoryLoading: false,
              historyErrorMessage: failure.errorMessage,
            ),
          );
        },
        (AttendanceHistoryPageEntity page) {
          emit(
            state.copyWith(
              isHistoryLoading: false,
              historyPage: page,
              hasLoadedHistory: true,
              clearHistoryErrorMessage: true,
            ),
          );
        },
      );
    } on Object catch (exception) {
      if (!isClosed && requestId == _historyRequestId) {
        emit(
          state.copyWith(
            isHistoryLoading: false,
            historyErrorMessage: ServerFailure(exception.toString())
                .errorMessage,
          ),
        );
      }
    }
  }

  Future<void> selectHistoryMonth(
    String? month, {
    required String languageCode,
  }) async {
    final String? normalized = _normalizedFilter(month);
    if (normalized == state.selectedHistoryMonth &&
        state.historyFromDate == null &&
        state.historyToDate == null) {
      return;
    }
    emit(
      state.copyWith(
        selectedHistoryMonth: normalized,
        clearSelectedHistoryMonth: normalized == null,
        clearHistoryFromDate: true,
        clearHistoryToDate: true,
      ),
    );
    await loadHistory(languageCode: languageCode);
  }

  Future<void> selectHistoryStatus(
    String status, {
    required String languageCode,
  }) async {
    if (status == state.selectedHistoryStatus) return;
    emit(state.copyWith(selectedHistoryStatus: status));
    await loadHistory(languageCode: languageCode);
  }

  Future<void> selectHistoryRange({
    String? from,
    String? to,
    required String languageCode,
  }) async {
    final String? normalizedFrom = _normalizedFilter(from);
    final String? normalizedTo = _normalizedFilter(to);
    if (normalizedFrom == state.historyFromDate &&
        normalizedTo == state.historyToDate &&
        state.selectedHistoryMonth == null) {
      return;
    }
    emit(
      state.copyWith(
        historyFromDate: normalizedFrom,
        clearHistoryFromDate: normalizedFrom == null,
        historyToDate: normalizedTo,
        clearHistoryToDate: normalizedTo == null,
        clearSelectedHistoryMonth: true,
      ),
    );
    await loadHistory(languageCode: languageCode);
  }

  Future<void> clearHistoryFilters({required String languageCode}) async {
    emit(
      state.copyWith(
        selectedHistoryStatus: 'all',
        clearSelectedHistoryMonth: true,
        clearHistoryFromDate: true,
        clearHistoryToDate: true,
      ),
    );
    await loadHistory(languageCode: languageCode);
  }

  @override
  Future<void> close() {
    _durationTimer?.cancel();
    return super.close();
  }

  String? _normalizedFilter(String? value) {
    if (value == null || value.trim().isEmpty || value == 'all') return null;
    return value.trim();
  }
}
