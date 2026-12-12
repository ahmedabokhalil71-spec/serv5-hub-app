import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../../core/widgets/pickers/app_picker_sheets.dart';
import '../../domain/entities/attendance_overview_entity.dart';
import '../manager/attendance_overview_cubit.dart';
import '../manager/attendance_overview_state.dart';
import '../utils/attendance_overview_pdf_generator.dart';
import 'widgets/attendance_employee_picker.dart';
import 'widgets/attendance_overview_summary_card.dart';
import 'widgets/attendance_overview_record_card.dart';

class AttendanceOverviewView extends StatefulWidget {
  const AttendanceOverviewView({super.key, this.onSharePdf});

  /// Optional override for sharing/saving generated PDF bytes (used in tests).
  final Future<bool> Function({
    required Uint8List bytes,
    required String filename,
  })?
  onSharePdf;

  @override
  State<AttendanceOverviewView> createState() => _AttendanceOverviewViewState();
}

class _AttendanceOverviewViewState extends State<AttendanceOverviewView> {
  static const List<String> _statuses = <String>[
    'all',
    'present',
    'in_progress',
    'late',
    'absent',
    'leave',
    'permission',
  ];

  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final AttendanceOverviewCubit cubit = context
          .read<AttendanceOverviewCubit>();
      if (!cubit.hasAdminAccess) {
        context.go(AppRoutes.home);
        return;
      }
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AttendanceOverviewCubit, AttendanceOverviewState>(
      builder: (BuildContext context, AttendanceOverviewState state) {
        final AttendanceOverviewCubit cubit = context
            .read<AttendanceOverviewCubit>();
        return Scaffold(
          backgroundColor: context.colors.background,
          appBar: AppBar(
            title: Text('attendance.overview.title'.tr()),
            leading: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            ),
            actions: <Widget>[
              if (_isExporting)
                Padding(
                  padding: EdgeInsetsDirectional.only(end: 16.w),
                  child: Center(
                    child: SizedBox(
                      width: 20.r,
                      height: 20.r,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.colors.primary,
                      ),
                    ),
                  ),
                )
              else
                IconButton(
                  key: const ValueKey<String>('attendance-overview-export-pdf'),
                  tooltip: 'attendance.overview.exportPdf'.tr(),
                  onPressed: state.isLoading
                      ? null
                      : () => _exportPdf(state, cubit),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                ),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 8.h),
                      child: _filtersCard(state, cubit),
                    ),
                  ),
                  if (state.isLoading)
                    SliverToBoxAdapter(
                      child: LinearProgressIndicator(
                        minHeight: 2.h,
                        color: context.colors.primary,
                        backgroundColor: context.colors.progressTrack,
                      ),
                    ),
                  if (state.data == null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _requestState(state),
                    )
                  else ...<Widget>[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 14.h),
                        child: AttendanceOverviewSummaryCard(data: state.data!),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          18.w,
                          0,
                          18.w,
                          10.h,
                        ),
                        child: _recordsHeading(state.data!),
                      ),
                    ),
                    if (state.data!.records.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _emptyState(),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 10.h),
                        sliver: SliverList.separated(
                          itemCount: state.data!.records.length,
                          separatorBuilder: (_, _) => SizedBox(height: 10.h),
                          itemBuilder: (BuildContext context, int index) {
                            final AttendanceOverviewRecordEntity record =
                                state.data!.records[index];
                            return AttendanceOverviewRecordCard(
                              key: ValueKey<String>(
                                '${record.employee.id}:${record.date}:$index',
                              ),
                              record: record,
                              employeeSpecific: state.data!.isEmployeeSpecific,
                            );
                          },
                        ),
                      ),
                    if (!state.data!.isEmployeeSpecific)
                      SliverToBoxAdapter(child: _pagination(state, cubit)),
                  ],
                  SliverToBoxAdapter(child: SizedBox(height: 18.h)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _filtersCard(
    AttendanceOverviewState state,
    AttendanceOverviewCubit cubit,
  ) {
    final AttendanceOverviewEmployeeEntity? selectedEmployee =
        state.selectedEmployee ??
        _findEmployee(state.employees, state.employeeId) ??
        _findEmployee(
          state.data?.records
                  .map(
                    (AttendanceOverviewRecordEntity record) => record.employee,
                  )
                  .toList(growable: false) ??
              const <AttendanceOverviewEmployeeEntity>[],
          state.employeeId,
        );

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.tune_rounded,
                size: 18.r,
                color: context.colors.primary,
              ),
              SizedBox(width: 8.w),
              Text(
                'attendance.overview.filters'.tr(),
                style: FontStyles.sectionTitle(context, fontSize: 15.sp),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          AttendanceEmployeePicker(
            state: state.copyWith(selectedEmployee: selectedEmployee),
            stateStream: cubit.stream,
            onSelected: (AttendanceOverviewEmployeeEntity? employee) {
              cubit.selectEmployee(
                employee,
                languageCode: context.locale.languageCode,
              );
            },
            onRetry: () => cubit.retryEmployeeOptions(
              languageCode: context.locale.languageCode,
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            children: <Widget>[
              Expanded(child: _dateRangeButton(state, cubit)),
              SizedBox(width: 10.w),
              Expanded(child: _statusDropdown(state, cubit)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateRangeButton(
    AttendanceOverviewState state,
    AttendanceOverviewCubit cubit,
  ) {
    final DateTime? from = DateTime.tryParse(state.fromDate);
    final DateTime? to = DateTime.tryParse(state.toDate);
    final DateFormat formatter = DateFormat.yMMMd(context.locale.toString());
    final String rangeLabel = from == null || to == null
        ? (state.fromDate == state.toDate
              ? state.fromDate
              : '${state.fromDate} — ${state.toDate}')
        : DateUtils.isSameDay(from, to)
        ? formatter.format(from)
        : '${formatter.format(from)} — ${formatter.format(to)}';

    return OutlinedButton(
      key: const ValueKey<String>('attendance-overview-date-range'),
      onPressed: () => _pickRange(state, cubit),
      style: OutlinedButton.styleFrom(
        minimumSize: Size(0, 54.h),
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        side: BorderSide(color: context.colors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.r),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.calendar_month_outlined,
            size: 17.r,
            color: context.colors.primary,
          ),
          SizedBox(width: 7.w),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'attendance.overview.dateRange'.tr(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.caption(context),
                ),
                Text(
                  rangeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontStyles.sansSemiBold(context, fontSize: 10.5.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusDropdown(
    AttendanceOverviewState state,
    AttendanceOverviewCubit cubit,
  ) {
    return Container(
      height: 54.h,
      padding: EdgeInsetsDirectional.only(start: 10.w, end: 6.w),
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.filter_list_rounded,
            size: 17.r,
            color: context.colors.primary,
          ),
          SizedBox(width: 6.w),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const ValueKey<String>('attendance-overview-status'),
                value: state.status,
                isExpanded: true,
                icon: const Icon(Icons.expand_more_rounded),
                items: _statuses
                    .map(
                      (String status) => DropdownMenuItem<String>(
                        value: status,
                        child: Text(
                          'attendance.overview.status.$status'.tr(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FontStyles.sansMedium(
                            context,
                            fontSize: 11.sp,
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (String? status) {
                  if (status != null) {
                    cubit.load(
                      languageCode: context.locale.languageCode,
                      status: status,
                    );
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestState(AttendanceOverviewState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final bool hasError = state.errorMessage != null;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              hasError ? Icons.cloud_off_outlined : Icons.event_note_outlined,
              size: 42.r,
              color: hasError
                  ? context.colors.error
                  : context.colors.textSecondary,
            ),
            SizedBox(height: 12.h),
            Text(
              hasError
                  ? state.errorMessage!
                  : 'attendance.overview.noData'.tr(),
              textAlign: TextAlign.center,
              style: FontStyles.body(context),
            ),
            if (hasError)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: TextButton.icon(
                  onPressed: () => _load(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text('attendance.overview.retry'.tr()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() => Center(
    child: Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.event_busy_outlined,
            size: 38.r,
            color: context.colors.textSecondary,
          ),
          SizedBox(height: 10.h),
          Text(
            'attendance.overview.noData'.tr(),
            textAlign: TextAlign.center,
            style: FontStyles.body(context),
          ),
        ],
      ),
    ),
  );

  Widget _recordsHeading(AttendanceOverviewEntity data) {
    final int? current = data.pagination.currentPage;
    final int? last = data.pagination.lastPage;
    final String? pageLabel =
        !data.isEmployeeSpecific && current != null && last != null && last > 1
        ? '$current / $last'
        : null;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'attendance.overview.records'.tr(),
            style: FontStyles.sectionTitle(context, fontSize: 16.sp),
          ),
        ),
        if (pageLabel != null)
          Text(pageLabel, style: FontStyles.caption(context)),
      ],
    );
  }

  Widget _pagination(
    AttendanceOverviewState state,
    AttendanceOverviewCubit cubit,
  ) {
    final int? lastPage = state.data?.pagination.lastPage;
    final int currentPage = state.data?.pagination.currentPage ?? state.page;
    if (lastPage == null || lastPage <= 1) return const SizedBox.shrink();

    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 2.h, 12.w, 12.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          TextButton.icon(
            onPressed: currentPage > 1
                ? () => cubit.load(
                    languageCode: context.locale.languageCode,
                    page: currentPage - 1,
                  )
                : null,
            icon: Icon(
              isRtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
            ),
            label: Text('attendance.overview.previous'.tr()),
          ),
          Text(
            '$currentPage / $lastPage',
            style: FontStyles.sansSemiBold(context, fontSize: 12.sp),
          ),
          TextButton.icon(
            onPressed: currentPage < lastPage
                ? () => cubit.load(
                    languageCode: context.locale.languageCode,
                    page: currentPage + 1,
                  )
                : null,
            icon: Icon(
              isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            ),
            label: Text('attendance.overview.next'.tr()),
          ),
        ],
      ),
    );
  }

  Future<void> _load() => context.read<AttendanceOverviewCubit>().load(
    languageCode: context.locale.languageCode,
  );

  Future<void> _exportPdf(
    AttendanceOverviewState state,
    AttendanceOverviewCubit cubit,
  ) async {
    if (_isExporting) return;
    final (String, String)? exportRange = await _pickExportRange(state);
    if (!mounted || exportRange == null) return;

    final String exportFromDate = exportRange.$1;
    final String exportToDate = exportRange.$2;
    final String languageCode = context.locale.languageCode;
    final AttendanceOverviewEmployeeEntity? selectedEmployee =
        state.selectedEmployee ??
        _findEmployee(state.employees, state.employeeId) ??
        _findEmployee(
          state.data?.records
                  .map(
                    (AttendanceOverviewRecordEntity record) => record.employee,
                  )
                  .toList(growable: false) ??
              const <AttendanceOverviewEmployeeEntity>[],
          state.employeeId,
        );

    setState(() => _isExporting = true);
    try {
      final result = await cubit.fetchAllRecordsForExport(
        languageCode: languageCode,
        fromDate: exportFromDate,
        toDate: exportToDate,
      );
      if (!mounted) return;

      if (result.isLeft()) {
        final String message = result.swap().fold(
          (_) => 'attendance.overview.exportFailed'.tr(),
          (failure) => failure.errorMessage,
        );
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(message)));
        return;
      }

      final AttendanceOverviewEntity reportData = result.getOrElse(
        () => throw StateError('Expected attendance overview data.'),
      );
      final Uint8List bytes = await AttendanceOverviewPdfGenerator.generate(
        data: reportData,
        fromDate: exportFromDate,
        toDate: exportToDate,
        statusKey: state.status,
        languageCode: languageCode,
        selectedEmployee: selectedEmployee,
      );
      final String filename = AttendanceOverviewPdfGenerator.buildFileName(
        fromDate: exportFromDate,
        toDate: exportToDate,
        employee: selectedEmployee,
      );

      final share =
          widget.onSharePdf ??
          ({required Uint8List bytes, required String filename}) =>
              Printing.sharePdf(bytes: bytes, filename: filename);
      await share(bytes: bytes, filename: filename);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('attendance.overview.exportFailed'.tr())),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<(String, String)?> _pickExportRange(
    AttendanceOverviewState state,
  ) async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final String todayStr = _formatDate(today);
    final String last7From = _formatDate(
      today.subtract(const Duration(days: 6)),
    );
    final String last15From = _formatDate(
      today.subtract(const Duration(days: 14)),
    );
    final String last30From = _formatDate(
      today.subtract(const Duration(days: 29)),
    );
    final String monthFrom = _formatDate(DateTime(today.year, today.month, 1));
    final bool isCurrentToday =
        state.fromDate == todayStr && state.toDate == todayStr;

    final List<AppPickerOption<_ExportRangePreset>> options =
        <AppPickerOption<_ExportRangePreset>>[
          if (!isCurrentToday)
            AppPickerOption<_ExportRangePreset>(
              value: _ExportRangePreset.current,
              label: 'attendance.overview.exportPreset.current'.tr(),
              secondaryLabel: state.fromDate == state.toDate
                  ? state.fromDate
                  : '${state.fromDate} — ${state.toDate}',
              icon: Icons.filter_alt_outlined,
            ),
          AppPickerOption<_ExportRangePreset>(
            value: _ExportRangePreset.today,
            label: 'attendance.overview.exportPreset.today'.tr(),
            secondaryLabel: todayStr,
            icon: Icons.today_outlined,
          ),
          AppPickerOption<_ExportRangePreset>(
            value: _ExportRangePreset.last7Days,
            label: 'attendance.overview.exportPreset.last7Days'.tr(),
            secondaryLabel: '$last7From — $todayStr',
            icon: Icons.date_range_outlined,
          ),
          AppPickerOption<_ExportRangePreset>(
            value: _ExportRangePreset.last15Days,
            label: 'attendance.overview.exportPreset.last15Days'.tr(),
            secondaryLabel: '$last15From — $todayStr',
            icon: Icons.date_range_outlined,
          ),
          AppPickerOption<_ExportRangePreset>(
            value: _ExportRangePreset.last30Days,
            label: 'attendance.overview.exportPreset.last30Days'.tr(),
            secondaryLabel: '$last30From — $todayStr',
            icon: Icons.calendar_month_outlined,
          ),
          AppPickerOption<_ExportRangePreset>(
            value: _ExportRangePreset.thisMonth,
            label: 'attendance.overview.exportPreset.thisMonth'.tr(),
            secondaryLabel: monthFrom == todayStr
                ? todayStr
                : '$monthFrom — $todayStr',
            icon: Icons.calendar_view_month_outlined,
          ),
          AppPickerOption<_ExportRangePreset>(
            value: _ExportRangePreset.custom,
            label: 'attendance.overview.exportPreset.custom'.tr(),
            secondaryLabel: 'attendance.overview.exportPreset.customHint'.tr(),
            icon: Icons.edit_calendar_outlined,
          ),
        ];

    final _ExportRangePreset? preset =
        await AppPickerSheets.showOptions<_ExportRangePreset>(
          context: context,
          title: 'attendance.overview.exportPdf'.tr(),
          subtitle: 'attendance.overview.exportPreset.subtitle'.tr(),
          options: options,
          selectedValue: isCurrentToday
              ? _ExportRangePreset.today
              : _ExportRangePreset.current,
          headerIcon: Icons.picture_as_pdf_outlined,
        );
    if (!mounted || preset == null) return null;

    switch (preset) {
      case _ExportRangePreset.current:
        return (state.fromDate, state.toDate);
      case _ExportRangePreset.today:
        return (todayStr, todayStr);
      case _ExportRangePreset.last7Days:
        return (last7From, todayStr);
      case _ExportRangePreset.last15Days:
        return (last15From, todayStr);
      case _ExportRangePreset.last30Days:
        return (last30From, todayStr);
      case _ExportRangePreset.thisMonth:
        return (monthFrom, todayStr);
      case _ExportRangePreset.custom:
        final DateTime start = DateTime.tryParse(state.fromDate) ?? today;
        final DateTime end = DateTime.tryParse(state.toDate) ?? today;
        final DateTimeRange? custom = await AppPickerSheets.showDateRange(
          context: context,
          locale: context.locale,
          firstDate: DateTime(today.year - 2),
          lastDate: DateTime(today.year + 1),
          initialDateRange: DateTimeRange(
            start: start.isAfter(end) ? end : start,
            end: end.isBefore(start) ? start : end,
          ),
        );
        if (custom == null) return null;
        return (_formatDate(custom.start), _formatDate(custom.end));
    }
  }

  Future<void> _pickRange(
    AttendanceOverviewState state,
    AttendanceOverviewCubit cubit,
  ) async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime start = DateTime.tryParse(state.fromDate) ?? today;
    final DateTime end = DateTime.tryParse(state.toDate) ?? today;
    final DateTimeRange? range = await AppPickerSheets.showDateRange(
      context: context,
      locale: context.locale,
      firstDate: DateTime(today.year - 2),
      lastDate: DateTime(today.year + 1),
      initialDateRange: DateTimeRange(
        start: start.isAfter(end) ? end : start,
        end: end.isBefore(start) ? start : end,
      ),
    );
    if (!mounted || range == null) return;
    cubit.load(
      languageCode: context.locale.languageCode,
      fromDate: _formatDate(range.start),
      toDate: _formatDate(range.end),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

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

enum _ExportRangePreset {
  current,
  today,
  last7Days,
  last15Days,
  last30Days,
  thisMonth,
  custom,
}
