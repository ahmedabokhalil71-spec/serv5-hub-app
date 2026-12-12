import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/failure/failures.dart';
import '../../../../core/network/auth_session_manager.dart';
import '../../domain/entities/early_checkout_request_entity.dart';
import '../../domain/usecases/decide_early_checkout_usecase.dart';
import '../../domain/usecases/get_early_checkout_requests_usecase.dart';
import 'early_checkout_requests_state.dart';

class EarlyCheckoutRequestsCubit extends Cubit<EarlyCheckoutRequestsState> {
  EarlyCheckoutRequestsCubit({
    required this._getEarlyCheckoutRequestsUseCase,
    required this._decideEarlyCheckoutUseCase,
    this._sessionManager,
  }) : super(const EarlyCheckoutRequestsState());

  final GetEarlyCheckoutRequestsUseCase _getEarlyCheckoutRequestsUseCase;
  final DecideEarlyCheckoutUseCase _decideEarlyCheckoutUseCase;
  final AuthSessionManager? _sessionManager;
  int _loadRequestId = 0;

  bool get hasSuperAdminAccess {
    final AuthSessionManager? session = _sessionManager;
    if (session == null) return true;
    return session.isAuthenticated &&
        AuthSessionManager.isSuperAdminRole(session.userRole);
  }

  Future<void> load({required String languageCode, String? status}) async {
    final int requestId = ++_loadRequestId;
    final String effectiveStatus = status ?? state.statusFilter;
    emit(
      state.copyWith(
        statusFilter: effectiveStatus,
        isLoading: true,
        isUnauthorized: false,
        isForbidden: false,
        clearError: true,
        clearFeedback: true,
      ),
    );
    final result = await _getEarlyCheckoutRequestsUseCase(
      status: effectiveStatus,
      languageCode: languageCode,
    );
    if (isClosed || requestId != _loadRequestId) return;
    result.fold(
      (Failure failure) {
        final bool unauthorized =
            failure.statusCode == 401 || failure.errorCode == 'unauthenticated';
        final bool forbidden =
            failure.statusCode == 403 ||
            failure.errorCode?.toUpperCase() == 'FORBIDDEN';
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: failure.errorMessage,
            isUnauthorized: unauthorized,
            isForbidden: forbidden,
          ),
        );
      },
      (List<EarlyCheckoutRequestEntity> items) {
        emit(
          state.copyWith(requests: items, isLoading: false, clearError: true),
        );
      },
    );
  }

  Future<bool> decide({
    required String attendanceId,
    required String action,
    String? reason,
    required String languageCode,
  }) async {
    if (state.processingAttendanceId != null) return false;
    emit(
      state.copyWith(
        processingAttendanceId: attendanceId,
        clearError: true,
        clearFeedback: true,
      ),
    );

    final result = await _decideEarlyCheckoutUseCase(
      attendanceId: attendanceId,
      action: action,
      reason: reason,
      languageCode: languageCode,
    );
    if (isClosed) return false;

    final bool succeeded = result.fold(
      (Failure failure) {
        final bool unauthorized =
            failure.statusCode == 401 || failure.errorCode == 'unauthenticated';
        if (!isClosed) {
          emit(
            state.copyWith(
              clearProcessingAttendanceId: true,
              errorMessage: failure.errorMessage,
              isUnauthorized: unauthorized,
              isForbidden: failure.statusCode == 403,
            ),
          );
        }
        return false;
      },
      (EarlyCheckoutActionResultEntity actionResult) {
        emit(
          state.copyWith(
            clearProcessingAttendanceId: true,
            feedbackMessage: actionResult.message,
          ),
        );
        return true;
      },
    );

    if (succeeded && !isClosed) {
      await load(languageCode: languageCode);
    }
    return succeeded;
  }
}
