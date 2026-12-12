import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serv5_hub/core/failure/failures.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';
import 'package:serv5_hub/features/requests/domain/repo/requests_repository.dart';
import 'package:serv5_hub/features/requests/domain/usecases/create_leave_request_usecase.dart';
import 'package:serv5_hub/features/requests/domain/usecases/create_permission_request_usecase.dart';
import 'package:serv5_hub/features/requests/domain/usecases/get_requests_usecase.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_cubit.dart';

class _ControlledRequestsRepository implements RequestsRepository {
  final List<Completer<Either<Failure, RequestsPageEntity>>> completers =
      <Completer<Either<Failure, RequestsPageEntity>>>[];
  final List<(String?, int)> calls = <(String?, int)>[];

  @override
  Future<Either<Failure, RequestsPageEntity>> getRequests({
    String? status,
    String? requestType,
    required int page,
    required String languageCode,
  }) {
    calls.add((status, page));
    final Completer<Either<Failure, RequestsPageEntity>> completer =
        Completer<Either<Failure, RequestsPageEntity>>();
    completers.add(completer);
    return completer.future;
  }

  @override
  Future<Either<Failure, RequestSubmissionEntity>> createLeaveRequest(
    CreateLeaveRequestEntity request, {
    required String languageCode,
  }) async =>
      const Right<Failure, RequestSubmissionEntity>(RequestSubmissionEntity());

  @override
  Future<Either<Failure, RequestSubmissionEntity>> createPermissionRequest(
    CreatePermissionRequestEntity request, {
    required String languageCode,
  }) async =>
      const Right<Failure, RequestSubmissionEntity>(RequestSubmissionEntity());
}

void main() {
  test('switching status during loadNextPage resets isLoadingMore and reloads page 1', () async {
    final _ControlledRequestsRepository repository =
        _ControlledRequestsRepository();
    final RequestsCubit cubit = RequestsCubit(
      GetRequestsUseCase(repository),
      CreateLeaveRequestUseCase(repository),
      CreatePermissionRequestUseCase(repository),
    );
    addTearDown(cubit.close);

    // Initial page 1 load (status = 'all', hasMore = true).
    final Future<void> initialLoad = cubit.loadRequests(languageCode: 'en');
    repository.completers[0].complete(
      const Right<Failure, RequestsPageEntity>(
        RequestsPageEntity(
          requests: <RequestEntity>[RequestEntity(id: 1, status: 'pending')],
          pagination: RequestsPaginationEntity(
            currentPage: 1,
            lastPage: 2,
            total: 2,
          ),
        ),
      ),
    );
    await initialLoad;
    expect(cubit.state.page?.pagination.hasMore, isTrue);

    // Start page 2 load, then switch status filter while page 2 is in flight.
    final Future<void> nextPageFuture = cubit.loadNextPage(languageCode: 'en');
    expect(cubit.state.isLoadingMore, isTrue);

    await cubit.selectStatus('approved', languageCode: 'en');

    // Complete stale page 2 response.
    repository.completers[1].complete(
      const Right<Failure, RequestsPageEntity>(
        RequestsPageEntity(
          requests: <RequestEntity>[RequestEntity(id: 2, status: 'pending')],
          pagination: RequestsPaginationEntity(
            currentPage: 2,
            lastPage: 2,
            total: 2,
          ),
        ),
      ),
    );
    await nextPageFuture;
    await Future<void>.delayed(Duration.zero);

    // Complete triggered page 1 load for 'approved'.
    expect(repository.calls.last, ('approved', 1));
    repository.completers[2].complete(
      const Right<Failure, RequestsPageEntity>(
        RequestsPageEntity(
          requests: <RequestEntity>[RequestEntity(id: 10, status: 'approved')],
          pagination: RequestsPaginationEntity(
            currentPage: 1,
            lastPage: 1,
            total: 1,
          ),
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.isLoadingMore, isFalse);
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.selectedStatus, 'approved');
    expect(cubit.state.page?.requests.single.id, 10);
  });
}
