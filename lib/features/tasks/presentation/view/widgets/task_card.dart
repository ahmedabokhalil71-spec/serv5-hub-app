import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../domain/entities/task_entity.dart';
import 'task_date_formatter.dart';
import 'task_status_badge.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({required this.task, required this.onTap, super.key});

  final TaskEntity task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    final String subtitle = <String>[
      task.team.trim(),
      task.description.trim(),
    ].where((String part) => part.isNotEmpty).join(' · ');

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18.r),
        side: BorderSide(color: colors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(15.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: FontStyles.sansBold(
                        context,
                        fontSize: 16.sp,
                        color: colors.onBackground,
                        height: 1.25,
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  TaskStatusBadge(status: null, priority: task.priority),
                ],
              ),
              if (subtitle.isNotEmpty) ...<Widget>[
                SizedBox(height: 7.h),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.sansRegular(
                    context,
                    fontSize: 12.5.sp,
                    color: colors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
              if (task.status == TaskStatus.inProgress) ...<Widget>[
                SizedBox(height: 12.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: LinearProgressIndicator(
                    value: task.progress,
                    minHeight: 5.h,
                    backgroundColor: colors.background,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                  ),
                ),
              ],
              SizedBox(height: 12.h),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      formatTaskDueDate(context, task.dueAt),
                      style: FontStyles.sansRegular(
                        context,
                        fontSize: 12.sp,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  TaskStatusBadge(status: task.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
