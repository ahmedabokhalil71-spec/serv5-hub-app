import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/failure/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/usecases/get_task_usecase.dart';
import '../../domain/usecases/update_task_usecase.dart';
import 'task_details_state.dart';

class TaskDetailsCubit extends Cubit<TaskDetailsState> {
  TaskDetailsCubit({
    required this._getTaskUseCase,
    required this._updateTaskUseCase,
  }) : super(const TaskDetailsState());

  final GetTaskUseCase _getTaskUseCase;
  final UpdateTaskUseCase _updateTaskUseCase;

  Future<void> loadTask(String id) async {
    emit(
      state.copyWith(isLoading: state.task == null, clearErrorMessage: true),
    );
    final result = await _getTaskUseCase(id);
    if (isClosed) return;

    result.fold(
      (Failure failure) {
        emit(
          state.copyWith(isLoading: false, errorMessage: failure.errorMessage),
        );
      },
      (TaskEntity task) {
        emit(state.copyWith(task: task, isLoading: false));
      },
    );
  }

  Future<TaskEntity?> advanceStatus() async {
    final TaskEntity? current = state.task;
    if (current == null || state.isSaving) return null;

    final TaskStatus nextStatus = switch (current.status) {
      TaskStatus.pending => TaskStatus.inProgress,
      TaskStatus.inProgress => TaskStatus.completed,
      TaskStatus.completed || TaskStatus.cancelled => TaskStatus.inProgress,
    };

    emit(state.copyWith(isSaving: true, clearErrorMessage: true));
    final result = await _updateTaskUseCase(current.id, nextStatus);
    if (isClosed) return null;

    final Failure? failure = result.fold(
      (Failure failure) => failure,
      (_) => null,
    );
    if (failure != null) {
      emit(state.copyWith(isSaving: false, errorMessage: failure.errorMessage));
      return null;
    }

    await loadTask(current.id);
    if (isClosed) return null;
    emit(state.copyWith(isSaving: false, hasChanged: true));
    return state.task;
  }
}
