import '../../domain/entities/task_entity.dart';

class TaskDetailsState {
  const TaskDetailsState({
    this.task,
    this.isLoading = true,
    this.isSaving = false,
    this.hasChanged = false,
    this.errorMessage,
  });

  final TaskEntity? task;
  final bool isLoading;
  final bool isSaving;
  final bool hasChanged;
  final String? errorMessage;

  TaskDetailsState copyWith({
    TaskEntity? task,
    bool? isLoading,
    bool? isSaving,
    bool? hasChanged,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return TaskDetailsState(
      task: task ?? this.task,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasChanged: hasChanged ?? this.hasChanged,
      errorMessage: clearErrorMessage
          ? null
          : errorMessage ?? this.errorMessage,
    );
  }
}
