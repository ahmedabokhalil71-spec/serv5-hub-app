import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/failure/failures.dart';
import '../../domain/entities/attendance_entity.dart';
import '../../domain/entities/early_checkout_request_entity.dart';
import '../../domain/usecases/check_in_usecase.dart';
import '../../domain/usecases/check_out_usecase.dart';
import '../../domain/usecases/get_today_attendance_usecase.dart';
import '../../domain/usecases/request_early_checkout_usecase.dart';
import 'check_in_state.dart';

class CheckInCubit extends Cubit<CheckInState> {
  CheckInCubit(
    this._checkInUseCase,
    this._checkOutUseCase,
    this._getTodayAttendanceUseCase, {
    this.requestEarlyCheckoutUseCase,
  }) : super(const CheckInInitial());

  final CheckInUseCase _checkInUseCase;
  final CheckOutUseCase _checkOutUseCase;
  final GetTodayAttendanceUseCase _getTodayAttendanceUseCase;
  final RequestEarlyCheckoutUseCase? requestEarlyCheckoutUseCase;

  bool _hasLoadedAttendance = false;
  bool _isBusy = false;
  bool _checkInAccepted = false;
  bool _checkOutAccepted = false;

  Future<void> loadTodayAttendance() async {
    if (_isBusy) return;
    _isBusy = true;

    try {
      emit(const AttendanceLoading());
      final result = await _getTodayAttendanceUseCase();
      if (isClosed) return;
      result.fold((Failure failure) => emit(AttendanceLoadFailure(failure)), (
        AttendanceEntity? attendance,
      ) {
        _hasLoadedAttendance = true;
        _checkInAccepted = attendance?.checkInTime != null;
        _checkOutAccepted = attendance?.checkOutTime != null;
        emit(AttendanceLoaded(attendance));
      });
    } on Exception catch (exception) {
      if (!isClosed) {
        emit(AttendanceLoadFailure(ServerFailure(exception.toString())));
      }
    } finally {
      // Fix: Release the lock on success, failure, and thrown exceptions.
      _isBusy = false;
    }
  }

  Future<void> checkIn() => _submit(AttendanceAction.checkIn);

  Future<void> checkOut() => _submit(AttendanceAction.checkOut);

  Future<void> requestEarlyCheckout({String? reason}) async {
    final RequestEarlyCheckoutUseCase? useCase = requestEarlyCheckoutUseCase;
    if (_isBusy ||
        useCase == null ||
        !_hasLoadedAttendance ||
        !_checkInAccepted ||
        _checkOutAccepted) {
      return;
    }
    _isBusy = true;

    try {
      emit(const EarlyCheckoutRequestSubmitting());
      final result = await useCase(reason: reason);
      if (isClosed) return;
      final bool succeeded = result.fold(
        (Failure failure) {
          emit(EarlyCheckoutRequestFailure(failure));
          return false;
        },
        (EarlyCheckoutActionResultEntity actionResult) {
          emit(EarlyCheckoutRequestSuccess(message: actionResult.message));
          return true;
        },
      );
      if (succeeded) await _refreshTodayAttendance();
    } on Exception catch (exception) {
      if (!isClosed) {
        emit(EarlyCheckoutRequestFailure(ServerFailure(exception.toString())));
      }
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _submit(AttendanceAction action) async {
    if (_isBusy || !_hasLoadedAttendance || !_canSubmit(action)) return;
    _isBusy = true;

    try {
      emit(CheckInSubmitting(action));
      final result = action == AttendanceAction.checkIn
          ? await _checkInUseCase()
          : await _checkOutUseCase();
      if (isClosed) return;
      final bool succeeded = result.fold(
        (Failure failure) {
          emit(CheckInFailure(failure, action));
          return false;
        },
        (AttendanceEntity attendance) {
          if (action == AttendanceAction.checkIn) {
            _checkInAccepted = true;
          } else {
            _checkOutAccepted = true;
          }
          emit(CheckInSuccess(attendance, action));
          return true;
        },
      );
      if (succeeded) await _refreshTodayAttendance();
    } on Exception catch (exception) {
      if (!isClosed) {
        emit(CheckInFailure(ServerFailure(exception.toString()), action));
      }
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _refreshTodayAttendance() async {
    try {
      final result = await _getTodayAttendanceUseCase();
      if (isClosed) return;
      result.fold((Failure failure) {}, (AttendanceEntity? attendance) {
        _hasLoadedAttendance = true;
        _checkInAccepted = _checkInAccepted || attendance?.checkInTime != null;
        _checkOutAccepted =
            _checkOutAccepted || attendance?.checkOutTime != null;
        emit(AttendanceLoaded(attendance));
      });
    } on Exception {
      return;
    }
  }

  bool _canSubmit(AttendanceAction action) {
    if (action == AttendanceAction.checkIn) {
      return !_checkInAccepted && !_checkOutAccepted;
    }
    return _checkInAccepted && !_checkOutAccepted;
  }
}
