import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/failure/failures.dart';
import '../../domain/entities/requests_entity.dart';
import '../../domain/usecases/create_leave_request_usecase.dart';
import '../../domain/usecases/create_permission_request_usecase.dart';
import '../../domain/usecases/get_requests_usecase.dart';
import 'requests_state.dart';

class RequestsCubit extends Cubit<RequestsState> {
  RequestsCubit(
    this._getRequestsUseCase,
    this._createLeaveRequestUseCase,
    this._createPermissionRequestUseCase,
  ) : super(const RequestsState());

  final GetRequestsUseCase _getRequestsUseCase;
  final CreateLeaveRequestUseCase _createLeaveRequestUseCase;
  final CreatePermissionRequestUseCase _createPermissionRequestUseCase;

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  String _languageCode = 'ar';
  final List<RequestEntity> _recentlyCreatedRequests = <RequestEntity>[];

  Future<void> loadRequests({String? languageCode}) async {
    if (languageCode != null) _languageCode = _apiLanguage(languageCode);
    if (_isLoading || _isLoadingMore || isClosed) return;
    _isLoading = true;
    final String requestedStatus = state.selectedStatus;
    final String requestedRequestType = state.selectedRequestType;
    final String requestedLanguage = _languageCode;
    emit(
      state.copyWith(
        isLoading: true,
        isLoadingMore: false,
        clearErrorMessage: true,
        lastSubmissionSucceeded: false,
        clearSubmissionMessage: true,
      ),
    );

    try {
      final result = await _getRequestsUseCase(
        status: requestedStatus,
        requestType: requestedRequestType,
        page: 1,
        languageCode: requestedLanguage,
      );
      if (isClosed) return;

      if (state.selectedStatus == requestedStatus &&
          state.selectedRequestType == requestedRequestType &&
          _languageCode == requestedLanguage) {
        result.fold(
          (failure) => emit(
            state.copyWith(
              isLoading: false,
              isLoadingMore: false,
              errorMessage: failure.errorMessage,
            ),
          ),
          (RequestsPageEntity page) => emit(
            state.copyWith(
              page: _withRecentRequests(page),
              isLoading: false,
              isLoadingMore: false,
              clearErrorMessage: true,
            ),
          ),
        );
      } else {
        emit(state.copyWith(isLoading: false, isLoadingMore: false));
      }
    } on Object catch (exception) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoading: false,
            isLoadingMore: false,
            errorMessage: ServerFailure(exception.toString()).errorMessage,
          ),
        );
      }
    } finally {
      _isLoading = false;
      if (!isClosed &&
          (state.selectedStatus != requestedStatus ||
              state.selectedRequestType != requestedRequestType ||
              _languageCode != requestedLanguage)) {
        unawaited(loadRequests());
      }
    }
  }

  Future<void> loadNextPage({String? languageCode}) async {
    if (languageCode != null) _languageCode = _apiLanguage(languageCode);
    final RequestsPageEntity? currentPage = state.page;
    if (_isLoading ||
        _isLoadingMore ||
        currentPage == null ||
        !currentPage.pagination.hasMore ||
        isClosed) {
      return;
    }

    _isLoadingMore = true;
    final String requestedStatus = state.selectedStatus;
    final String requestedRequestType = state.selectedRequestType;
    final String requestedLanguage = _languageCode;
    emit(state.copyWith(isLoadingMore: true, clearErrorMessage: true));
    try {
      final result = await _getRequestsUseCase(
        status: requestedStatus,
        requestType: requestedRequestType,
        page: currentPage.pagination.currentPage + 1,
        languageCode: requestedLanguage,
      );
      if (isClosed) return;

      if (state.selectedStatus == requestedStatus &&
          state.selectedRequestType == requestedRequestType &&
          _languageCode == requestedLanguage) {
        result.fold(
          (failure) => emit(
            state.copyWith(
              isLoadingMore: false,
              errorMessage: failure.errorMessage,
            ),
          ),
          (RequestsPageEntity nextPage) => emit(
            state.copyWith(
              page: RequestsPageEntity(
                requests: _appendDistinct(
                  currentPage.requests,
                  nextPage.requests,
                ),
                balanceCard: nextPage.balanceCard ?? currentPage.balanceCard,
                balances: nextPage.balances.isEmpty
                    ? currentPage.balances
                    : nextPage.balances,
                filterOptions:
                    nextPage.filterOptions.statuses.isEmpty &&
                        nextPage.filterOptions.requestTypes.isEmpty &&
                        nextPage.filterOptions.leaveTypes.isEmpty
                    ? currentPage.filterOptions
                    : nextPage.filterOptions,
                pagination: nextPage.pagination,
              ),
              isLoadingMore: false,
              clearErrorMessage: true,
            ),
          ),
        );
      } else {
        emit(state.copyWith(isLoadingMore: false));
      }
    } on Object catch (exception) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isLoadingMore: false,
            errorMessage: ServerFailure(exception.toString()).errorMessage,
          ),
        );
      }
    } finally {
      _isLoadingMore = false;
      if (!isClosed &&
          (state.selectedStatus != requestedStatus ||
              state.selectedRequestType != requestedRequestType ||
              _languageCode != requestedLanguage)) {
        unawaited(loadRequests());
      }
    }
  }

  Future<void> selectStatus(
    String status, {
    required String languageCode,
  }) async {
    _languageCode = _apiLanguage(languageCode);
    if (status == state.selectedStatus) return;
    emit(state.copyWith(selectedStatus: status));
    await loadRequests(languageCode: languageCode);
  }

  Future<void> selectRequestType(
    String requestType, {
    required String languageCode,
  }) async {
    _languageCode = _apiLanguage(languageCode);
    if (requestType == state.selectedRequestType) return;
    emit(state.copyWith(selectedRequestType: requestType));
    await loadRequests(languageCode: languageCode);
  }

  void clearSubmissionError() {
    if (state.submissionError == null && state.fieldErrors.isEmpty) return;
    emit(state.copyWith(clearSubmissionError: true, clearFieldErrors: true));
  }

  Future<void> createLeaveRequest(
    CreateLeaveRequestEntity request, {
    required String languageCode,
  }) async {
    final String requestLanguage = _apiLanguage(languageCode);
    _languageCode = requestLanguage;
    await _submit(
      () => _createLeaveRequestUseCase(request, languageCode: requestLanguage),
    );
  }

  Future<void> createPermissionRequest(
    CreatePermissionRequestEntity request, {
    required String languageCode,
  }) async {
    final String requestLanguage = _apiLanguage(languageCode);
    _languageCode = requestLanguage;
    await _submit(
      () => _createPermissionRequestUseCase(
        request,
        languageCode: requestLanguage,
      ),
    );
  }

  Future<void> _submit(
    Future<Either<Failure, RequestSubmissionEntity>> Function() submit,
  ) async {
    if (_isSubmitting || isClosed) return;
    _isSubmitting = true;
    emit(
      state.copyWith(
        isSubmitting: true,
        lastSubmissionSucceeded: false,
        clearSubmissionError: true,
        clearSubmissionMessage: true,
        clearFieldErrors: true,
      ),
    );

    try {
      final result = await submit();
      if (isClosed) return;
      result.fold((failure) => emit(state.withSubmissionFailure(failure)), (
        RequestSubmissionEntity response,
      ) {
        final RequestEntity? created = response.request;
        if (created != null) {
          _recentlyCreatedRequests.removeWhere(
            (RequestEntity request) => _sameRequest(request, created),
          );
          _recentlyCreatedRequests.insert(0, created);
        }
        emit(
          state.copyWith(
            page: state.page == null || created == null
                ? null
                : _withRecentRequests(state.page!),
            isSubmitting: false,
            lastSubmissionSucceeded: true,
            submissionMessage: response.message,
            clearSubmissionError: true,
            clearFieldErrors: true,
          ),
        );
      });
    } on Object catch (exception) {
      if (!isClosed) {
        emit(state.withSubmissionFailure(ServerFailure(exception.toString())));
      }
    } finally {
      _isSubmitting = false;
    }
  }

  RequestsPageEntity _withRecentRequests(RequestsPageEntity page) {
    final List<RequestEntity> visibleRecent = <RequestEntity>[];
    for (final RequestEntity request in _recentlyCreatedRequests.toList(
      growable: false,
    )) {
      final bool exists = page.requests.any(
        (RequestEntity item) => _sameRequest(item, request),
      );
      if (exists) {
        _recentlyCreatedRequests.removeWhere(
          (RequestEntity item) => _sameRequest(item, request),
        );
      } else if (_matchesCurrentFilters(request)) {
        visibleRecent.add(request);
      }
    }
    if (visibleRecent.isEmpty) return page;
    return RequestsPageEntity(
      requests: _appendDistinct(visibleRecent, page.requests),
      balanceCard: page.balanceCard,
      balances: page.balances,
      filterOptions: page.filterOptions,
      pagination: page.pagination,
    );
  }

  bool _matchesCurrentFilters(RequestEntity request) =>
      (state.selectedStatus == 'all' ||
          request.status == state.selectedStatus) &&
      (state.selectedRequestType == 'all' ||
          request.requestType == state.selectedRequestType);

  static List<RequestEntity> _appendDistinct(
    List<RequestEntity> existing,
    List<RequestEntity> incoming,
  ) {
    final List<RequestEntity> merged = List<RequestEntity>.from(existing);
    for (final RequestEntity request in incoming) {
      if (!merged.any((RequestEntity item) => _sameRequest(item, request))) {
        merged.add(request);
      }
    }
    return merged;
  }

  static bool _sameRequest(RequestEntity first, RequestEntity second) {
    if (first.uuid != null && second.uuid != null) {
      return first.uuid == second.uuid;
    }
    if (first.id != null && second.id != null) {
      return first.id == second.id;
    }
    return identical(first, second);
  }

  static String _apiLanguage(String languageCode) =>
      languageCode == 'ar' ? 'ar' : 'en';
}
