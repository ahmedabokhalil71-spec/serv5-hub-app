import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../domain/entities/attendance_overview_entity.dart';
import '../../manager/attendance_overview_state.dart';

class AttendanceEmployeePicker extends StatelessWidget {
  const AttendanceEmployeePicker({
    required this.state,
    required this.stateStream,
    required this.onSelected,
    required this.onRetry,
    super.key,
  });

  final AttendanceOverviewState state;
  final Stream<AttendanceOverviewState> stateStream;
  final ValueChanged<AttendanceOverviewEmployeeEntity?> onSelected;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AttendanceOverviewEmployeeEntity? employee =
        state.selectedEmployee ??
        _findEmployee(state.employees, state.employeeId);
    final bool isAllEmployeesSelected = state.employeeId == null;
    final String title = isAllEmployeesSelected
        ? 'attendance.overview.allEmployees'.tr()
        : _employeeName(employee);

    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        key: const ValueKey<String>('attendance-overview-employee-picker'),
        borderRadius: BorderRadius.circular(16.r),
        onTap: () => _openPicker(context),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            border: Border.all(color: context.colors.border),
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42.r,
                height: 42.r,
                decoration: BoxDecoration(
                  color: context.colors.selectedTint,
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(
                  isAllEmployeesSelected
                      ? Icons.groups_2_outlined
                      : Icons.person_outline_rounded,
                  color: context.colors.primary,
                  size: 22.r,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'attendance.overview.employee'.tr(),
                      style: FontStyles.caption(context),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FontStyles.sansSemiBold(context, fontSize: 13.sp),
                    ),
                    if (!isAllEmployeesSelected &&
                        employee?.employeeCode?.isNotEmpty == true)
                      Text(
                        employee!.employeeCode!,
                        style: FontStyles.caption(context),
                      ),
                  ],
                ),
              ),
              if (state.isLoadingEmployees)
                SizedBox(
                  width: 18.r,
                  height: 18.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.r,
                    color: context.colors.primary,
                  ),
                )
              else
                Icon(
                  Icons.expand_more_rounded,
                  color: context.colors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (BuildContext context) => StreamBuilder<AttendanceOverviewState>(
        stream: stateStream,
        initialData: state,
        builder:
            (
              BuildContext context,
              AsyncSnapshot<AttendanceOverviewState> snapshot,
            ) {
              final AttendanceOverviewState currentState =
                  snapshot.data ?? state;
              return _AttendanceEmployeePickerSheet(
                employees: currentState.employees,
                selectedEmployeeId: currentState.employeeId,
                isAllEmployeesSelected: currentState.employeeId == null,
                isLoading: currentState.isLoadingEmployees,
                isComplete: currentState.areEmployeesComplete,
                errorMessage: currentState.employeeOptionsError,
                onSelected: onSelected,
                onRetry: onRetry,
              );
            },
      ),
    );
  }

  static String _employeeName(AttendanceOverviewEmployeeEntity? employee) {
    final String? name = employee?.name?.trim();
    if (name != null && name.isNotEmpty) return name;
    final String? code = employee?.employeeCode?.trim();
    if (code != null && code.isNotEmpty) return code;
    return '—';
  }

  static AttendanceOverviewEmployeeEntity? _findEmployee(
    Iterable<AttendanceOverviewEmployeeEntity> employees,
    int? id,
  ) {
    if (id == null) return null;
    for (final AttendanceOverviewEmployeeEntity employee in employees) {
      if (employee.id == id) return employee;
    }
    return null;
  }
}

class _AttendanceEmployeePickerSheet extends StatefulWidget {
  const _AttendanceEmployeePickerSheet({
    required this.employees,
    required this.selectedEmployeeId,
    required this.isAllEmployeesSelected,
    required this.isLoading,
    required this.isComplete,
    required this.errorMessage,
    required this.onSelected,
    required this.onRetry,
  });

  final List<AttendanceOverviewEmployeeEntity> employees;
  final int? selectedEmployeeId;
  final bool isAllEmployeesSelected;
  final bool isLoading;
  final bool isComplete;
  final String? errorMessage;
  final ValueChanged<AttendanceOverviewEmployeeEntity?> onSelected;
  final VoidCallback onRetry;

  @override
  State<_AttendanceEmployeePickerSheet> createState() =>
      _AttendanceEmployeePickerSheetState();
}

class _AttendanceEmployeePickerSheetState
    extends State<_AttendanceEmployeePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final String query = _query.trim().toLowerCase();
    final List<AttendanceOverviewEmployeeEntity> visibleEmployees = widget
        .employees
        .where((AttendanceOverviewEmployeeEntity employee) {
          final String searchable =
              '${employee.name ?? ''} ${employee.employeeCode ?? ''}'
                  .toLowerCase();
          return searchable.contains(query);
        })
        .toList(growable: false);

    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.78,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 38.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: context.colors.border,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ),
                SizedBox(height: 18.h),
                Text(
                  'attendance.overview.selectEmployee'.tr(),
                  style: FontStyles.sectionTitle(context),
                ),
                SizedBox(height: 14.h),
                TextField(
                  key: const ValueKey<String>(
                    'attendance-overview-employee-search',
                  ),
                  onChanged: (String value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'attendance.overview.searchEmployees'.tr(),
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: context.colors.background,
                    contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: BorderSide(color: context.colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: BorderSide(color: context.colors.border),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                _allEmployeesRow(context),
                if (widget.isLoading) ...<Widget>[
                  SizedBox(height: 12.h),
                  const LinearProgressIndicator(),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    child: Center(
                      child: Text(
                        'attendance.overview.loadingEmployees'.tr(),
                        style: FontStyles.caption(context),
                      ),
                    ),
                  ),
                ] else if (widget.errorMessage != null) ...<Widget>[
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    child: Column(
                      children: <Widget>[
                        Text(
                          'attendance.overview.employeeListError'.tr(),
                          textAlign: TextAlign.center,
                          style: FontStyles.body(
                            context,
                            color: context.colors.error,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: widget.onRetry,
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text('attendance.overview.retry'.tr()),
                        ),
                      ],
                    ),
                  ),
                ] else if (widget.isComplete &&
                    visibleEmployees.isEmpty) ...<Widget>[
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 24.h),
                    child: Center(
                      child: Text(
                        query.isEmpty
                            ? 'attendance.overview.noEmployees'.tr()
                            : 'attendance.overview.noMatchingEmployees'.tr(),
                        textAlign: TextAlign.center,
                        style: FontStyles.body(context),
                      ),
                    ),
                  ),
                ],
                if (visibleEmployees.isNotEmpty)
                  Expanded(
                    child: ListView.separated(
                      itemCount: visibleEmployees.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1.h, color: context.colors.divider),
                      itemBuilder: (BuildContext context, int index) {
                        final AttendanceOverviewEmployeeEntity employee =
                            visibleEmployees[index];
                        return _employeeRow(context, employee);
                      },
                    ),
                  )
                else
                  const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _allEmployeesRow(BuildContext context) {
    final bool selected = widget.isAllEmployeesSelected;
    return ListTile(
      key: const ValueKey<String>('attendance-overview-all-employees'),
      contentPadding: EdgeInsets.symmetric(horizontal: 8.w),
      leading: CircleAvatar(
        backgroundColor: context.colors.selectedTint,
        child: Icon(Icons.groups_2_outlined, color: context.colors.primary),
      ),
      title: Text(
        'attendance.overview.allEmployees'.tr(),
        style: FontStyles.sansSemiBold(context, fontSize: 13.sp),
      ),
      trailing: selected
          ? Icon(Icons.check_circle, color: context.colors.primary)
          : null,
      onTap: () {
        Navigator.of(context).pop();
        widget.onSelected(null);
      },
    );
  }

  Widget _employeeRow(
    BuildContext context,
    AttendanceOverviewEmployeeEntity employee,
  ) {
    final bool selected = employee.id == widget.selectedEmployeeId;
    final String name = employee.name?.trim().isNotEmpty == true
        ? employee.name!.trim()
        : employee.employeeCode ?? '—';
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 8.w),
      leading: CircleAvatar(
        backgroundColor: selected
            ? context.colors.primary
            : context.colors.mutedSurface,
        foregroundColor: selected
            ? context.colors.onPrimary
            : context.colors.primary,
        child: Text(
          name.isNotEmpty ? name.characters.first.toUpperCase() : '•',
          style: FontStyles.sansSemiBold(context, fontSize: 12.sp),
        ),
      ),
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: FontStyles.sansSemiBold(context, fontSize: 13.sp),
      ),
      subtitle: employee.employeeCode?.isNotEmpty == true
          ? Text(employee.employeeCode!, style: FontStyles.caption(context))
          : null,
      trailing: selected
          ? Icon(Icons.check_circle, color: context.colors.primary)
          : null,
      onTap: () {
        Navigator.of(context).pop();
        widget.onSelected(employee);
      },
    );
  }
}
