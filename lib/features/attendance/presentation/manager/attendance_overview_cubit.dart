import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/failure/failures.dart';
import '../../../../core/network/auth_session_manager.dart';
import '../../domain/entities/attendance_overview_entity.dart';
import '../../domain/usecases/get_attendance_overview_usecase.dart';
import 'attendance_overview_state.dart';

class AttendanceOverviewCubit extends Cubit<AttendanceOverviewState> {
  AttendanceOverviewCubit(
    this._getAttendanceOverview, {
    this._sessionManager,
    DateTime Function()? now,
  }) : super(_initialState(now ?? DateTime.now));

  static const int _perPage = 15;

  final GetAttendanceOverviewUseCase _getAttendanceOverview;
  final AuthSessionManager? _sessionManager;
  int _overviewRequestId = 0;
  int _employeeOptionsRequestId = 0;
  bool _isEmployeeOptionsLoopRunning = false;

  bool get hasAdminAccess {
    final AuthSessionManager? session = _sessionManager;
    if (session == null) return true;
    return session.isAuthenticated &&
        AuthSessionManager.isAdminRole(session.userRole);
  }

  Future<void> load({
    required String languageCode,
    String? fromDate,
    String? toDate,
    String? status,
    int? employeeId,
    bool clearEmployee = false,
    int? page,
  }) async {
    final String nextFromDate = fromDate ?? state.fromDate;
    final String nextToDate = toDate ?? state.toDate;
    final String nextStatus = status ?? state.status;
    final int? nextEmployeeId = clearEmployee
        ? null
        : employeeId ?? state.employeeId;
    final bool filtersChanged =
        nextFromDate != state.fromDate ||
        nextToDate != state.toDate ||
        nextStatus != state.status ||
        nextEmployeeId != state.employeeId;
    final int nextPage = filtersChanged ? 1 : page ?? state.page;
    final String optionsFilterKey = _filterKey(
      nextFromDate,
      nextToDate,
      nextStatus,
    );
    final bool loadEmployeeOptions =
        optionsFilterKey != state.employeeOptionsFilterKey ||
        (!state.areEmployeesComplete && !_isEmployeeOptionsLoopRunning);
    final int optionsRequestId = loadEmployeeOptions
        ? ++_employeeOptionsRequestId
        : _employeeOptionsRequestId;
    final int requestId = ++_overviewRequestId;

    emit(
      state.copyWith(
        fromDate: nextFromDate,
        toDate: nextToDate,
        status: nextStatus,
        employeeId: nextEmployeeId,
        clearEmployee: clearEmployee,
        clearSelectedEmployee:
            clearEmployee || nextEmployeeId != state.employeeId,
        page: nextPage,
        clearData: true,
        isLoading: true,
        clearError: true,
        clearEmployees: loadEmployeeOptions,
        isLoadingEmployees: loadEmployeeOptions
            ? true
            : state.isLoadingEmployees,
        areEmployeesComplete: loadEmployeeOptions
            ? false
            : state.areEmployeesComplete,
        clearEmployeeOptionsError: loadEmployeeOptions,
        employeeOptionsFilterKey: optionsFilterKey,
        employeeOptionsNextPage: loadEmployeeOptions
            ? 1
            : state.employeeOptionsNextPage,
        clearEmployeeOptionsLastPage: loadEmployeeOptions,
      ),
    );

    Future<void>? employeeOptionsFuture;
    if (loadEmployeeOptions && nextEmployeeId != null) {
      employeeOptionsFuture = _loadEmployeeOptions(
        fromDate: nextFromDate,
        toDate: nextToDate,
        status: nextStatus,
        languageCode: languageCode,
        requestId: optionsRequestId,
      );
    }

    try {
      final result = await _getAttendanceOverview(
        fromDate: nextFromDate,
        toDate: nextToDate,
        status: nextStatus,
        employeeId: nextEmployeeId,
        page: nextPage,
        perPage: _perPage,
        languageCode: languageCode,
      );
      if (isClosed || requestId != _overviewRequestId) return;

      if (result.isLeft()) {
        final Failure failure = result.swap().getOrElse(
          () => const ServerFailure('Unable to load attendance.'),
        );
        emit(
          state.copyWith(isLoading: false, errorMessage: failure.errorMessage),
        );
        if (loadEmployeeOptions && nextEmployeeId == null) {
          _setEmployeeOptionsFailure(optionsRequestId, failure.errorMessage);
        }
        return;
      }

      final AttendanceOverviewEntity data = result.getOrElse(
        () => throw StateError('Expected attendance overview data.'),
      );
      emit(
        state.copyWith(
          data: data,
          isLoading: false,
          clearError: true,
          selectedEmployee:
              state.selectedEmployee ??
              _employeeFromRecords(data.records, nextEmployeeId),
        ),
      );

      if (loadEmployeeOptions && nextEmployeeId == null) {
        await _loadEmployeeOptions(
          fromDate: nextFromDate,
          toDate: nextToDate,
          status: nextStatus,
          languageCode: languageCode,
          requestId: optionsRequestId,
          firstPage: nextPage == 1 ? data : null,
        );
      } else {
        await employeeOptionsFuture;
      }
    } on Failure catch (failure) {
      if (isClosed || requestId != _overviewRequestId) return;
      emit(
        state.copyWith(isLoading: false, errorMessage: failure.errorMessage),
      );
      if (loadEmployeeOptions && nextEmployeeId == null) {
        _setEmployeeOptionsFailure(optionsRequestId, failure.errorMessage);
      }
    } on Exception catch (exception) {
      if (isClosed || requestId != _overviewRequestId) return;
      final String message = ServerFailure(exception.toString()).errorMessage;
      emit(state.copyWith(isLoading: false, errorMessage: message));
      if (loadEmployeeOptions && nextEmployeeId == null) {
        _setEmployeeOptionsFailure(optionsRequestId, message);
      }
    }
  }

  Future<void> selectEmployee(
    AttendanceOverviewEmployeeEntity? employee, {
    required String languageCode,
  }) async {
    if (employee?.id == state.employeeId &&
        (employee == null || employee == state.selectedEmployee)) {
      return;
    }
    emit(
      state.copyWith(
        employeeId: employee?.id,
        clearEmployee: employee == null,
        selectedEmployee: employee,
        clearSelectedEmployee: employee == null,
      ),
    );
    await load(languageCode: languageCode, page: 1);
  }

  Future<void> retryEmployeeOptions({required String languageCode}) async {
    final int requestId = ++_employeeOptionsRequestId;
    emit(
      state.copyWith(
        clearEmployees: true,
        isLoadingEmployees: true,
        areEmployeesComplete: false,
        clearEmployeeOptionsError: true,
        employeeOptionsNextPage: 1,
        clearEmployeeOptionsLastPage: true,
      ),
    );
    await _loadEmployeeOptions(
      fromDate: state.fromDate,
      toDate: state.toDate,
      status: state.status,
      languageCode: languageCode,
      requestId: requestId,
    );
  }

  /// Fetches all pages matching the requested date range (defaulting to the
  /// active filters) so exported reports include every record without altering
  /// the visible screen state.
  Future<Either<Failure, AttendanceOverviewEntity>> fetchAllRecordsForExport({
    required String languageCode,
    String? fromDate,
    String? toDate,
  }) async {
    final String targetFromDate = fromDate ?? state.fromDate;
    final String targetToDate = toDate ?? state.toDate;
    final bool matchesCurrentRange =
        targetFromDate == state.fromDate && targetToDate == state.toDate;
    final AttendanceOverviewEntity? current = state.data;
    final bool canReuseFirstPage =
        matchesCurrentRange &&
        current != null &&
        (current.isEmployeeSpecific ||
            (current.pagination.currentPage ?? state.page) == 1);

    final List<AttendanceOverviewRecordEntity> allRecords =
        <AttendanceOverviewRecordEntity>[];
    AttendanceOverviewEntity? firstPageData;
    int pageNumber = 1;

    if (canReuseFirstPage) {
      firstPageData = current;
      allRecords.addAll(current.records);
      if (current.isEmployeeSpecific ||
          current.records.isEmpty ||
          !_hasNextPage(current, pageNumber: 1, perPage: _perPage)) {
        return Right<Failure, AttendanceOverviewEntity>(current);
      }
      pageNumber = 2;
    }

    _isEmployeeOptionsLoopRunning = true;
    try {
      while (true) {
        final Either<Failure, AttendanceOverviewEntity> result =
            await _getAttendanceOverview(
              fromDate: targetFromDate,
              toDate: targetToDate,
              status: state.status,
              employeeId: state.employeeId,
              page: pageNumber,
              perPage: _perPage,
              languageCode: languageCode,
            );
        if (result.isLeft()) {
          return Left<Failure, AttendanceOverviewEntity>(
            result.swap().getOrElse(
              () => const ServerFailure('Unable to export attendance report.'),
            ),
          );
        }
        final AttendanceOverviewEntity pageData = result.getOrElse(
          () => throw StateError('Expected attendance overview data.'),
        );
        firstPageData ??= pageData;
        allRecords.addAll(pageData.records);

        if (pageData.isEmployeeSpecific ||
            pageData.records.isEmpty ||
            !_hasNextPage(
              pageData,
              pageNumber: pageNumber,
              perPage: _perPage,
            )) {
          break;
        }
        pageNumber++;
      }

      final AttendanceOverviewEntity base = firstPageData;
      return Right<Failure, AttendanceOverviewEntity>(
        AttendanceOverviewEntity(
          records: List<AttendanceOverviewRecordEntity>.unmodifiable(
            allRecords,
          ),
          summary: base.summary,
          pagination: AttendanceOverviewPaginationEntity(
            currentPage: 1,
            lastPage: 1,
            perPage: allRecords.length,
            total: allRecords.length,
          ),
          filters: base.filters,
        ),
      );
    } on Failure catch (failure) {
      return Left<Failure, AttendanceOverviewEntity>(failure);
    } on Exception catch (exception) {
      return Left<Failure, AttendanceOverviewEntity>(
        ServerFailure(exception.toString()),
      );
    }
  }

  Future<void> _loadEmployeeOptions({
    required String fromDate,
    required String toDate,
    required String status,
    required String languageCode,
    required int requestId,
    AttendanceOverviewEntity? firstPage,
  }) async {
    final Map<int, AttendanceOverviewEmployeeEntity> uniqueEmployees =
        <int, AttendanceOverviewEmployeeEntity>{};
    int pageNumber = 1;
    AttendanceOverviewEntity? pageData = firstPage;

    _isEmployeeOptionsLoopRunning = true;
    try {
      while (true) {
        if (isClosed || requestId != _employeeOptionsRequestId) return;
        if (pageData == null) {
          final result = await _getAttendanceOverview(
            fromDate: fromDate,
            toDate: toDate,
            status: status,
            page: pageNumber,
            perPage: _perPage,
            languageCode: languageCode,
          );
          if (isClosed || requestId != _employeeOptionsRequestId) return;
          if (result.isLeft()) {
            final Failure failure = result.swap().getOrElse(
              () => const ServerFailure('Unable to load employees.'),
            );
            _setEmployeeOptionsFailure(requestId, failure.errorMessage);
            return;
          }
          pageData = result.getOrElse(
            () => throw StateError('Expected attendance overview data.'),
          );
        }

        for (final AttendanceOverviewRecordEntity record in pageData.records) {
          final AttendanceOverviewEmployeeEntity employee = record.employee;
          final int? id = employee.id;
          if (id != null && id > 0) {
            uniqueEmployees.putIfAbsent(id, () => employee);
          }
        }

        final int? reportedLastPage = pageData.pagination.lastPage;
        final int reportedPerPage = pageData.pagination.perPage ?? _perPage;
        final int? reportedTotal = pageData.pagination.total;
        emit(
          state.copyWith(
            employees: _sortedEmployees(uniqueEmployees.values),
            employeeOptionsNextPage: pageNumber + 1,
            employeeOptionsLastPage:
                reportedLastPage ??
                (reportedTotal == null
                    ? null
                    : (reportedTotal / reportedPerPage).ceil()),
            clearEmployeeOptionsError: true,
          ),
        );

        if (pageData.records.isEmpty ||
            !_hasNextPage(
              pageData,
              pageNumber: pageNumber,
              perPage: _perPage,
            )) {
          break;
        }
        pageNumber++;
        pageData = null;
      }

      if (isClosed || requestId != _employeeOptionsRequestId) return;
      emit(
        state.copyWith(
          employees: _sortedEmployees(uniqueEmployees.values),
          isLoadingEmployees: false,
          areEmployeesComplete: true,
          employeeOptionsNextPage: pageNumber + 1,
          employeeOptionsLastPage: pageNumber,
          clearEmployeeOptionsError: true,
        ),
      );
    } on Failure catch (failure) {
      _setEmployeeOptionsFailure(requestId, failure.errorMessage);
    } on Exception catch (exception) {
      _setEmployeeOptionsFailure(
        requestId,
        ServerFailure(exception.toString()).errorMessage,
      );
    } finally {
      if (requestId == _employeeOptionsRequestId) {
        _isEmployeeOptionsLoopRunning = false;
      }
    }
  }

  void _setEmployeeOptionsFailure(int requestId, String message) {
    if (isClosed || requestId != _employeeOptionsRequestId) return;
    emit(
      state.copyWith(
        isLoadingEmployees: false,
        areEmployeesComplete: false,
        employeeOptionsError: message,
      ),
    );
  }

  static bool _hasNextPage(
    AttendanceOverviewEntity page, {
    required int pageNumber,
    required int perPage,
  }) {
    final int? lastPage = page.pagination.lastPage;
    if (lastPage != null) return pageNumber < lastPage;
    final int? total = page.pagination.total;
    if (total != null) {
      final int pageSize = page.pagination.perPage ?? perPage;
      return pageNumber * pageSize < total;
    }
    return page.records.length >= perPage;
  }

  static List<AttendanceOverviewEmployeeEntity> _sortedEmployees(
    Iterable<AttendanceOverviewEmployeeEntity> employees,
  ) {
    final List<AttendanceOverviewEmployeeEntity> sorted = employees.toList(
      growable: false,
    );
    sorted.sort((a, b) {
      final String aName = (a.name ?? a.employeeCode ?? '').toLowerCase();
      final String bName = (b.name ?? b.employeeCode ?? '').toLowerCase();
      final int nameOrder = aName.compareTo(bName);
      return nameOrder != 0
          ? nameOrder
          : (a.employeeCode ?? '').compareTo(b.employeeCode ?? '');
    });
    return sorted;
  }

  static AttendanceOverviewEmployeeEntity? _employeeFromRecords(
    List<AttendanceOverviewRecordEntity> records,
    int? employeeId,
  ) {
    if (employeeId == null) return null;
    for (final AttendanceOverviewRecordEntity record in records) {
      if (record.employee.id == employeeId) return record.employee;
    }
    return null;
  }

  static String _filterKey(String fromDate, String toDate, String status) =>
      '$fromDate|$toDate|$status';

  static AttendanceOverviewState _initialState(DateTime Function() now) {
    // The overview opens on today's attendance by default.
    final String today = _formatDate(now());
    return AttendanceOverviewState(fromDate: today, toDate: today);
  }

  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
