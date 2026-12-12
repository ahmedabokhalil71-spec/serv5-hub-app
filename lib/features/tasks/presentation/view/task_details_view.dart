import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/navigation/navigation_context_extension.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../domain/entities/task_entity.dart';
import '../manager/task_details_cubit.dart';
import '../manager/task_details_state.dart';
import 'widgets/task_date_formatter.dart';
import 'widgets/task_status_badge.dart';

class TaskDetailsView extends StatelessWidget {
  const TaskDetailsView({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TaskDetailsCubit>(
      create: (_) => getIt<TaskDetailsCubit>()..loadTask(taskId),
      child: _TaskDetailsContent(taskId: taskId),
    );
  }
}

class _TaskDetailsContent extends StatelessWidget {
  const _TaskDetailsContent({required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<TaskDetailsCubit, TaskDetailsState>(
          listenWhen: (TaskDetailsState previous, TaskDetailsState current) =>
              previous.errorMessage != current.errorMessage &&
              current.errorMessage != null,
          listener: (BuildContext context, TaskDetailsState state) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text('tasks.actionFailed'.tr())),
              );
          },
          builder: (BuildContext context, TaskDetailsState state) {
            if (state.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.task == null) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        state.errorMessage == null
                            ? 'tasks.taskNotFound'.tr()
                            : 'tasks.loadFailed'.tr(),
                        textAlign: TextAlign.center,
                        style: FontStyles.body(context),
                      ),
                      if (state.errorMessage != null) ...<Widget>[
                        SizedBox(height: 12.h),
                        TextButton(
                          onPressed: () =>
                              context.read<TaskDetailsCubit>().loadTask(taskId),
                          child: Text('tasks.tryAgain'.tr()),
                        ),
                      ],
                      TextButton(
                        onPressed: () => context.pop(state.hasChanged),
                        child: Text('tasks.back'.tr()),
                      ),
                    ],
                  ),
                ),
              );
            }

            final TaskEntity task = state.task!;
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsetsDirectional.fromSTEB(20.w, 24.h, 20.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _DetailsHeader(
                    title: task.title,
                    onBack: () => context.pop(state.hasChanged),
                  ),
                  SizedBox(height: 24.h),
                  _TaskSummary(task: task),
                  SizedBox(height: 12.h),
                  _TaskInformation(task: task),
                  SizedBox(height: 16.h),
                  Text(
                    'tasks.activity'.tr(),
                    style: FontStyles.sansBold(
                      context,
                      fontSize: 17.sp,
                      color: colors.onBackground,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  _TaskActivity(task: task),
                  SizedBox(height: 10.h),
                  _StatusHint(status: task.status),
                  SizedBox(height: 14.h),
                  SizedBox(
                    width: double.infinity,
                    height: 52.h,
                    child: ElevatedButton(
                      onPressed: state.isSaving
                          ? null
                          : () => context
                                .read<TaskDetailsCubit>()
                                .advanceStatus(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                      child: state.isSaving
                          ? SizedBox(
                              width: 20.r,
                              height: 20.r,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : Text(
                              _actionLabel(task.status).tr(),
                              style: FontStyles.sansSemiBold(
                                context,
                                fontSize: 15.sp,
                                color: colors.onPrimary,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static String _actionLabel(TaskStatus status) => switch (status) {
    TaskStatus.pending => 'tasks.startTask',
    TaskStatus.inProgress => 'tasks.markComplete',
    TaskStatus.completed || TaskStatus.cancelled => 'tasks.reopenTask',
  };
}

class _DetailsHeader extends StatelessWidget {
  const _DetailsHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        SizedBox(
          width: 42.r,
          height: 42.r,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'tasks.back'.tr(),
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.onBackground,
              side: BorderSide(color: colors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15.r),
              ),
            ),
            icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18.r),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'tasks.details'.tr(),
                style: FontStyles.sansSemiBold(
                  context,
                  fontSize: 13.sp,
                  color: colors.textSecondary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: FontStyles.sansBold(
                  context,
                  fontSize: 26.sp,
                  height: 1.15,
                  color: colors.onBackground,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskSummary extends StatelessWidget {
  const _TaskSummary({required this.task});

  final TaskEntity task;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              TaskStatusBadge(status: task.status),
              TaskStatusBadge(status: null, priority: task.priority),
            ],
          ),
          SizedBox(height: 15.h),
          Text(
            task.title,
            style: FontStyles.sansBold(
              context,
              fontSize: 20.sp,
              height: 1.25,
              color: colors.onBackground,
            ),
          ),
          SizedBox(height: 9.h),
          Text(
            task.description,
            style: FontStyles.sansRegular(
              context,
              fontSize: 14.sp,
              height: 1.45,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskInformation extends StatelessWidget {
  const _TaskInformation({required this.task});

  final TaskEntity task;

  @override
  Widget build(BuildContext context) {
    final List<(String, String)> rows = <(String, String)>[
      ('tasks.dueDate'.tr(), formatTaskDueDateTime(context, task.dueAt)),
      if (task.assignedBy.trim().isNotEmpty)
        ('tasks.assignedBy'.tr(), task.assignedBy.trim()),
      if (task.assignedTo != null && task.assignedTo!.trim().isNotEmpty)
        ('tasks.assignedToLabel'.tr(), task.assignedTo!.trim()),
      if (task.team.trim().isNotEmpty) ('tasks.team'.tr(), task.team.trim()),
    ];
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        children: <Widget>[
          for (int index = 0; index < rows.length; index++)
            _InformationRow(
              label: rows[index].$1,
              value: rows[index].$2,
              last: index == rows.length - 1,
            ),
        ],
      ),
    );
  }
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Container(
      constraints: BoxConstraints(minHeight: 47.h),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: FontStyles.sansRegular(
                context,
                fontSize: 13.sp,
                color: colors.textSecondary,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: FontStyles.sansBold(
                context,
                fontSize: 13.sp,
                color: colors.onBackground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskActivity extends StatelessWidget {
  const _TaskActivity({required this.task});

  final TaskEntity task;

  @override
  Widget build(BuildContext context) {
    final DateTime? startedAt = task.startedAt;
    final DateTime? completedAt = task.completedAt;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        children: <Widget>[
          if (startedAt != null)
            _ActivityRow(
              title: 'tasks.taskStarted'.tr(),
              subtitle: formatTaskDueDateTime(context, startedAt),
              badge: task.status == TaskStatus.inProgress
                  ? 'tasks.current'.tr()
                  : null,
            ),
          _ActivityRow(
            title: task.assignedBy.trim().isEmpty
                ? 'tasks.created'.tr()
                : 'tasks.createdBy'.tr(
                    namedArgs: <String, String>{'name': task.assignedBy.trim()},
                  ),
            subtitle: formatTaskActivityDate(context, task.createdAt),
            badge: 'tasks.created'.tr(),
            last: completedAt == null,
          ),
          if (completedAt != null)
            _ActivityRow(
              title: 'tasks.taskCompleted'.tr(),
              subtitle: formatTaskDueDateTime(context, completedAt),
              badge: 'tasks.current'.tr(),
              last: true,
            ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.title,
    required this.subtitle,
    this.badge,
    this.last = false,
  });

  final String title;
  final String subtitle;
  final String? badge;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    return Container(
      constraints: BoxConstraints(minHeight: 70.h),
      padding: EdgeInsets.symmetric(vertical: 9.h),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  title,
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 14.sp,
                    color: colors.onBackground,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  subtitle,
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 12.sp,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: badge == 'tasks.current'.tr()
                    ? colors.aiTint
                    : colors.successTint,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                badge!,
                style: FontStyles.sansBold(
                  context,
                  fontSize: 11.sp,
                  color: badge == 'tasks.current'.tr()
                      ? colors.aiAccent
                      : colors.successStrong,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusHint extends StatelessWidget {
  const _StatusHint({required this.status});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final String hint = switch (status) {
      TaskStatus.pending => 'tasks.pendingHint',
      TaskStatus.inProgress => 'tasks.statusHint',
      TaskStatus.completed || TaskStatus.cancelled => 'tasks.completedHint',
    };
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 11.h),
      decoration: BoxDecoration(
        color: colors.aiTint,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.north_east_rounded, size: 18.r, color: colors.aiAccent),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              hint.tr(),
              style: FontStyles.sansRegular(
                context,
                fontSize: 12.sp,
                color: colors.aiAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
