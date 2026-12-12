import '../../domain/entities/task_entity.dart';

enum TaskFilter { all, pending, inProgress, completed, cancelled }

enum TaskPriorityFilter { all, low, medium, high, urgent }

class TasksState {
  const TasksState({
    this.tasks = const <TaskEntity>[],
    this.filter = TaskFilter.all,
    this.priorityFilter = TaskPriorityFilter.all,
    this.search = '',
    this.total = 0,
    this.unfilteredTotal,
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.canCreateTasks = false,
    this.errorMessage,
  });

  final List<TaskEntity> tasks;
  final TaskFilter filter;
  final TaskPriorityFilter priorityFilter;
  final String search;
  final int total;
  final int? unfilteredTotal;
  final int currentPage;
  final int lastPage;
  final bool isLoading;
  final bool isLoadingMore;
  final bool canCreateTasks;
  final String? errorMessage;

  List<TaskEntity> get visibleTasks => tasks;

  int get allCount => unfilteredTotal ?? total;

  int get openCount =>
      filter == TaskFilter.all ||
          filter == TaskFilter.pending ||
          filter == TaskFilter.inProgress
      ? total
      : (unfilteredTotal ?? total);

  bool get hasMore => currentPage < lastPage;

  int get dueSoonCount {
    final DateTime now = DateTime.now();
    final DateTime endOfToday = DateTime(
      now.year,
      now.month,
      now.day,
      23,
      59,
      59,
      999,
    );
    return tasks
        .where(
          (TaskEntity task) =>
              task.status != TaskStatus.completed &&
              task.status != TaskStatus.cancelled &&
              !task.dueAt.isAfter(endOfToday),
        )
        .length;
  }

  TasksState copyWith({
    List<TaskEntity>? tasks,
    TaskFilter? filter,
    TaskPriorityFilter? priorityFilter,
    String? search,
    int? total,
    int? unfilteredTotal,
    int? currentPage,
    int? lastPage,
    bool? isLoading,
    bool? isLoadingMore,
    bool? canCreateTasks,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      filter: filter ?? this.filter,
      priorityFilter: priorityFilter ?? this.priorityFilter,
      search: search ?? this.search,
      total: total ?? this.total,
      unfilteredTotal: unfilteredTotal ?? this.unfilteredTotal,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      canCreateTasks: canCreateTasks ?? this.canCreateTasks,
      errorMessage: clearErrorMessage
          ? null
          : errorMessage ?? this.errorMessage,
    );
  }
}
