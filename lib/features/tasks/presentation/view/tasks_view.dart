import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/navigation_context_extension.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../domain/entities/task_entity.dart';
import '../manager/tasks_cubit.dart';
import '../manager/tasks_state.dart';
import 'widgets/task_card.dart';
import 'widgets/task_create_sheet.dart';

class TasksView extends StatelessWidget {
  const TasksView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TasksCubit>(
      create: (_) => getIt<TasksCubit>()..loadTasks(),
      child: const _TasksContent(),
    );
  }
}

class _TasksContent extends StatelessWidget {
  const _TasksContent();

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<TasksCubit, TasksState>(
          listenWhen: (TasksState previous, TasksState current) =>
              previous.errorMessage != current.errorMessage &&
              current.errorMessage != null,
          listener: (BuildContext context, TasksState state) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    state.errorMessage ?? 'tasks.actionFailed'.tr(),
                  ),
                ),
              );
          },
          builder: (BuildContext context, TasksState state) {
            if (state.isLoading &&
                state.tasks.isEmpty &&
                state.search.isEmpty &&
                state.filter == TaskFilter.all &&
                state.priorityFilter == TaskPriorityFilter.all) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.errorMessage != null && state.tasks.isEmpty) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'tasks.loadFailed'.tr(),
                        textAlign: TextAlign.center,
                        style: FontStyles.body(context),
                      ),
                      SizedBox(height: 12.h),
                      TextButton(
                        onPressed: context.read<TasksCubit>().loadTasks,
                        child: Text('tasks.tryAgain'.tr()),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: context.read<TasksCubit>().loadTasks,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsetsDirectional.fromSTEB(20.w, 24.h, 20.w, 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _TasksHeader(
                      showAdd: state.canCreateTasks,
                      onAddPressed: () => _showCreateTask(context),
                    ),
                    SizedBox(height: 24.h),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _TaskSummaryCard(
                            label: 'tasks.open'.tr(),
                            value: state.openCount.toString(),
                            caption: 'tasks.assignedToYou'.tr(),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: _TaskSummaryCard(
                            label: 'tasks.dueToday'.tr(),
                            value: state.dueSoonCount.toString(),
                            caption: 'tasks.needsAttention'.tr(),
                            valueColor: colors.secondary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    _TaskSearchField(
                      initialValue: state.search,
                      onSubmitted: context.read<TasksCubit>().setSearch,
                    ),
                    SizedBox(height: 8.h),
                    _TaskFilters(
                      selectedFilter: state.filter,
                      taskCount: state.allCount,
                      onSelected: context.read<TasksCubit>().selectFilter,
                    ),
                    SizedBox(height: 8.h),
                    _TaskPriorityFilters(
                      selectedFilter: state.priorityFilter,
                      onSelected: context
                          .read<TasksCubit>()
                          .selectPriorityFilter,
                    ),
                    if (state.isLoading) ...<Widget>[
                      SizedBox(height: 10.h),
                      LinearProgressIndicator(
                        minHeight: 2.5.h,
                        color: colors.primary,
                        backgroundColor: colors.progressTrack,
                      ),
                    ],
                    SizedBox(height: 14.h),
                    if (state.visibleTasks.isEmpty)
                      _EmptyTasksMessage()
                    else
                      ...state.visibleTasks.map(
                        (TaskEntity task) => Padding(
                          padding: EdgeInsets.only(bottom: 10.h),
                          child: TaskCard(
                            task: task,
                            onTap: () => _openTask(context, task),
                          ),
                        ),
                      ),
                    if (state.hasMore)
                      Padding(
                        padding: EdgeInsets.only(top: 6.h),
                        child: SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            key: const ValueKey<String>('tasks-load-more'),
                            onPressed: state.isLoadingMore
                                ? null
                                : () => context.read<TasksCubit>().loadTasks(
                                    reset: false,
                                  ),
                            child: state.isLoadingMore
                                ? SizedBox(
                                    width: 18.r,
                                    height: 18.r,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text('tasks.loadMore'.tr()),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openTask(BuildContext context, TaskEntity task) async {
    final Object? changed = await context.pushNamed(
      AppRoutes.taskDetailsName,
      pathParameters: <String, String>{'taskId': task.id},
    );
    if (changed == true && context.mounted) {
      await context.read<TasksCubit>().loadTasks();
    }
  }

  Future<void> _showCreateTask(BuildContext context) async {
    final TasksCubit cubit = context.read<TasksCubit>();
    final bool? created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surfaceElevated,
      builder: (BuildContext context) =>
          TaskCreateSheet(onCreate: cubit.createTask),
    );
    if (!context.mounted || created != true) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('tasks.taskCreated'.tr())));
  }
}

class _TasksHeader extends StatelessWidget {
  const _TasksHeader({required this.onAddPressed, required this.showAdd});

  final VoidCallback onAddPressed;
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'tasks.eyebrow'.tr(),
                style: FontStyles.sansSemiBold(
                  context,
                  fontSize: 13.sp,
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                'tasks.title'.tr(),
                style: FontStyles.sansBold(
                  context,
                  fontSize: 30.sp,
                  color: colors.onBackground,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
        if (showAdd)
          SizedBox(
            width: 42.r,
            height: 42.r,
            child: IconButton(
              key: const ValueKey<String>('add-task-button'),
              onPressed: onAddPressed,
              tooltip: 'tasks.newTask'.tr(),
              style: IconButton.styleFrom(
                backgroundColor: colors.surface,
                foregroundColor: colors.onBackground,
                side: BorderSide(color: colors.border, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15.r),
                ),
              ),
              icon: Icon(Icons.add_rounded, size: 25.r),
            ),
          ),
      ],
    );
  }
}

class _TaskSummaryCard extends StatelessWidget {
  const _TaskSummaryCard({
    required this.label,
    required this.value,
    required this.caption,
    this.valueColor,
  });

  final String label;
  final String value;
  final String caption;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Container(
      constraints: BoxConstraints(minHeight: 94.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: FontStyles.sansRegular(
              context,
              fontSize: 12.sp,
              color: colors.textSecondary,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            value,
            style: FontStyles.sansBold(
              context,
              fontSize: 23.sp,
              color: valueColor ?? colors.onBackground,
              height: 1.1,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FontStyles.sansRegular(
              context,
              fontSize: 11.5.sp,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskSearchField extends StatefulWidget {
  const _TaskSearchField({
    required this.initialValue,
    required this.onSubmitted,
  });

  final String initialValue;
  final ValueChanged<String> onSubmitted;

  @override
  State<_TaskSearchField> createState() => _TaskSearchFieldState();
}

class _TaskSearchFieldState extends State<_TaskSearchField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void didUpdateWidget(covariant _TaskSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _controller.text.trim()) {
      _controller.text = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const ValueKey<String>('task-search-field'),
      controller: _controller,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'tasks.searchHint'.tr(),
        prefixIcon: const Icon(Icons.search_rounded),
      ),
    );
  }
}

class _TaskPriorityFilters extends StatelessWidget {
  const _TaskPriorityFilters({
    required this.selectedFilter,
    required this.onSelected,
  });

  final TaskPriorityFilter selectedFilter;
  final ValueChanged<TaskPriorityFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TaskPriorityFilter.values.map((TaskPriorityFilter filter) {
          final bool selected = filter == selectedFilter;
          final AppColorsExtension colors = context.colors;
          final String label = filter == TaskPriorityFilter.all
              ? 'tasks.priority.all'.tr()
              : 'tasks.priority.${filter.name}'.tr();

          return Padding(
            padding: EdgeInsetsDirectional.only(end: 7.w),
            child: Semantics(
              button: true,
              selected: selected,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey<String>('task-priority-filter-${filter.name}'),
                  onTap: () => onSelected(filter),
                  borderRadius: BorderRadius.circular(14.r),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: EdgeInsets.symmetric(
                      horizontal: 13.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? colors.aiTint : colors.surface,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: selected ? colors.selectedTint : colors.border,
                        width: selected ? 1.2 : 1,
                      ),
                    ),
                    child: Text(
                      label,
                      style: FontStyles.sansBold(
                        context,
                        fontSize: 11.5.sp,
                        color: selected ? colors.primary : colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _TaskFilters extends StatelessWidget {
  const _TaskFilters({
    required this.selectedFilter,
    required this.taskCount,
    required this.onSelected,
  });

  final TaskFilter selectedFilter;
  final int taskCount;
  final ValueChanged<TaskFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TaskFilter.values.map((TaskFilter filter) {
          final bool selected = filter == selectedFilter;
          final AppColorsExtension colors = context.colors;
          final String label = filter == TaskFilter.all
              ? 'tasks.allCount'.tr(
                  namedArgs: <String, String>{'count': '$taskCount'},
                )
              : 'tasks.filter.${filter.name}'.tr();

          return Padding(
            padding: EdgeInsetsDirectional.only(end: 7.w),
            child: Semantics(
              button: true,
              selected: selected,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey<String>('task-filter-${filter.name}'),
                  onTap: () => onSelected(filter),
                  borderRadius: BorderRadius.circular(14.r),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: EdgeInsets.symmetric(
                      horizontal: 13.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? colors.aiTint : colors.surface,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: selected ? colors.selectedTint : colors.border,
                        width: selected ? 1.2 : 1,
                      ),
                    ),
                    child: Text(
                      label,
                      style: FontStyles.sansBold(
                        context,
                        fontSize: 11.5.sp,
                        color: selected ? colors.primary : colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _EmptyTasksMessage extends StatelessWidget {
  const _EmptyTasksMessage();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 30.h),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Text(
        'tasks.empty'.tr(),
        textAlign: TextAlign.center,
        style: FontStyles.body(context, color: context.colors.textSecondary),
      ),
    );
  }
}
