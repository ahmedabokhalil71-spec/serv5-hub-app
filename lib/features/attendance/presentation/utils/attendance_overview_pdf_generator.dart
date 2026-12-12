import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/attendance_overview_entity.dart';

/// Aggregated per-employee attendance totals for multi-day company reports so
/// each employee appears on a single summary row instead of repeating once per
/// day.
class AttendanceEmployeeReportRow {
  const AttendanceEmployeeReportRow({
    required this.employee,
    required this.presentCount,
    required this.inProgressCount,
    required this.lateCount,
    required this.absentCount,
    required this.leaveCount,
    required this.permissionCount,
    required this.totalDelayMinutes,
    required this.totalWorkMinutes,
    required this.hasWorkMinutes,
  });

  final AttendanceOverviewEmployeeEntity employee;
  final int presentCount;
  final int inProgressCount;
  final int lateCount;
  final int absentCount;
  final int leaveCount;
  final int permissionCount;
  final int totalDelayMinutes;
  final int totalWorkMinutes;
  final bool hasWorkMinutes;
}

/// Generates a branded, multi-page PDF attendance report for
/// `AttendanceOverviewView` with full Arabic (RTL) and English (LTR) support.
class AttendanceOverviewPdfGenerator {
  const AttendanceOverviewPdfGenerator._();

  /// Returns `true` when the report spans multiple days for all employees, in
  /// which case records are aggregated into one summary row per employee.
  static bool shouldAggregateByEmployee({
    required String fromDate,
    required String toDate,
    required AttendanceOverviewEntity data,
    AttendanceOverviewEmployeeEntity? selectedEmployee,
  }) =>
      fromDate != toDate &&
      !data.isEmployeeSpecific &&
      selectedEmployee == null;

  /// Groups daily [records] into one sorted [AttendanceEmployeeReportRow] per
  /// employee.
  static List<AttendanceEmployeeReportRow> aggregateByEmployee(
    List<AttendanceOverviewRecordEntity> records,
  ) {
    final Map<String, _EmployeeAccumulator> grouped =
        <String, _EmployeeAccumulator>{};

    for (final AttendanceOverviewRecordEntity record in records) {
      final String key = _employeeGroupKey(record.employee);
      final _EmployeeAccumulator acc = grouped.putIfAbsent(
        key,
        () => _EmployeeAccumulator(record.employee),
      );
      acc.add(record);
    }

    final List<AttendanceEmployeeReportRow> rows = grouped.values
        .map((_EmployeeAccumulator acc) => acc.build())
        .toList(growable: false);

    rows.sort((AttendanceEmployeeReportRow a, AttendanceEmployeeReportRow b) {
      final String aName = (a.employee.name ?? a.employee.employeeCode ?? '')
          .toLowerCase();
      final String bName = (b.employee.name ?? b.employee.employeeCode ?? '')
          .toLowerCase();
      final int nameOrder = aName.compareTo(bName);
      if (nameOrder != 0) return nameOrder;
      return (a.employee.employeeCode ?? '').compareTo(
        b.employee.employeeCode ?? '',
      );
    });
    return rows;
  }

  static String _employeeGroupKey(AttendanceOverviewEmployeeEntity employee) {
    if (employee.id != null) return 'id:${employee.id}';
    final String code = employee.employeeCode?.trim() ?? '';
    if (code.isNotEmpty) return 'code:$code';
    final String name = employee.name?.trim() ?? '';
    return 'name:$name';
  }

  static const PdfColor _brandNavy = PdfColor.fromInt(0xFF16205C);
  static const PdfColor _primary = PdfColor.fromInt(0xFF2558A7);
  static const PdfColor _surfaceTint = PdfColor.fromInt(0xFFF4F6FA);
  static const PdfColor _border = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor _textPrimary = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _textSecondary = PdfColor.fromInt(0xFF475569);

  /// Builds a sanitized filename reflecting the active date range and employee.
  static String buildFileName({
    required String fromDate,
    required String toDate,
    AttendanceOverviewEmployeeEntity? employee,
  }) {
    final String datePart = fromDate == toDate
        ? fromDate
        : '${fromDate}_to_$toDate';
    final String? rawCode = employee?.employeeCode?.trim();
    final String employeePart = (rawCode != null && rawCode.isNotEmpty)
        ? '_${rawCode.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}'
        : '';
    return 'attendance_report_$datePart$employeePart.pdf';
  }

  /// Generates PDF bytes for [data] using the bundled `IBMPlexSansArabic`
  /// fonts (which cover both Arabic and Latin glyphs).
  static Future<Uint8List> generate({
    required AttendanceOverviewEntity data,
    required String fromDate,
    required String toDate,
    required String statusKey,
    required String languageCode,
    AttendanceOverviewEmployeeEntity? selectedEmployee,
    DateTime? generatedAt,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) async {
    final bool isRtl = languageCode == 'ar';
    final pw.Font regular =
        regularFont ??
        pw.Font.ttf(
          await rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'),
        );
    final pw.Font bold =
        boldFont ??
        pw.Font.ttf(
          await rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'),
        );

    final DateTime now = generatedAt ?? DateTime.now();
    final String localeTag = isRtl ? 'ar' : 'en';
    final String dateRangeLabel = fromDate == toDate
        ? fromDate
        : '$fromDate — $toDate';
    final String employeeLabel = _employeeLabel(selectedEmployee);
    final String statusLabel = 'attendance.overview.status.$statusKey'.tr();
    final String generatedLabel = DateFormat('yyyy-MM-dd  HH:mm').format(now);

    final pw.Document document = pw.Document(
      title: 'attendance.overview.title'.tr(),
      author: 'Serv5 Hub',
    );

    final pw.PageTheme pageTheme = pw.PageTheme(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.fromLTRB(24, 24, 24, 28),
      textDirection: isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final bool aggregateEmployees = shouldAggregateByEmployee(
      fromDate: fromDate,
      toDate: toDate,
      data: data,
      selectedEmployee: selectedEmployee,
    );

    document.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        header: (pw.Context context) => context.pageNumber == 1
            ? pw.SizedBox()
            : _buildContinuationHeader(
                title: 'attendance.overview.title'.tr(),
                dateRange: dateRangeLabel,
              ),
        footer: (pw.Context context) =>
            _buildFooter(context, generatedLabel: generatedLabel),
        build: (pw.Context context) => <pw.Widget>[
          _buildHeroHeader(
            title: 'attendance.overview.title'.tr(),
            generatedLabel: generatedLabel,
            dateRangeLabel: dateRangeLabel,
            employeeLabel: employeeLabel,
            statusLabel: statusLabel,
          ),
          pw.SizedBox(height: 14),
          _buildSummarySection(data: data, languageCode: languageCode),
          pw.SizedBox(height: 16),
          pw.Text(
            aggregateEmployees
                ? 'attendance.overview.employeeSummary'.tr()
                : 'attendance.overview.records'.tr(),
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: _brandNavy,
            ),
          ),
          pw.SizedBox(height: 6),
          if (data.records.isEmpty)
            _buildEmptyRecordsBox()
          else if (aggregateEmployees)
            _buildEmployeeSummaryTable(
              rows: aggregateByEmployee(data.records),
              isRtl: isRtl,
            )
          else
            _buildRecordsTable(
              records: data.records,
              employeeSpecific: data.isEmployeeSpecific,
              languageCode: languageCode,
              localeTag: localeTag,
              isRtl: isRtl,
            ),
        ],
      ),
    );

    return document.save();
  }

  static pw.Widget _buildHeroHeader({
    required String title,
    required String generatedLabel,
    required String dateRangeLabel,
    required String employeeLabel,
    required String statusLabel,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _brandNavy,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: <pw.Widget>[
              pw.Expanded(
                child: pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
              pw.Text(
                '${'attendance.overview.reportGeneratedAt'.tr()}: $generatedLabel',
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColor.fromInt(0xFFDCE6F7),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Wrap(
            spacing: 12,
            runSpacing: 6,
            children: <pw.Widget>[
              _filterBadge(
                label: 'attendance.overview.dateRange'.tr(),
                value: dateRangeLabel,
              ),
              _filterBadge(
                label: 'attendance.overview.employee'.tr(),
                value: employeeLabel,
              ),
              _filterBadge(
                label: 'attendance.overview.statusFilter'.tr(),
                value: statusLabel,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _filterBadge({
    required String label,
    required String value,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFF233075),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Text(
        '$label: $value',
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.white),
      ),
    );
  }

  static pw.Widget _buildContinuationHeader({
    required String title,
    required String dateRange,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.only(bottom: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _border)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: _brandNavy,
            ),
          ),
          pw.Text(
            dateRange,
            style: const pw.TextStyle(fontSize: 9, color: _textSecondary),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSummarySection({
    required AttendanceOverviewEntity data,
    required String languageCode,
  }) {
    final AttendanceOverviewSummaryEntity summary = data.summary;
    final int? total = summary.totalRecords ?? data.pagination.total;
    final double? workHours =
        data.safeSummaryWorkHours ??
        (data.safeSummaryWorkMinutes == null
            ? null
            : data.safeSummaryWorkMinutes! / 60);

    final List<(String, String)> items = <(String, String)>[
      ('attendance.overview.summary.total'.tr(), total?.toString() ?? '—'),
      (
        'attendance.overview.summary.delay'.tr(),
        _summaryDelayLabel(summary, languageCode),
      ),
      (
        'attendance.overview.status.present'.tr(),
        summary.presentCount?.toString() ?? '—',
      ),
      (
        'attendance.overview.status.in_progress'.tr(),
        summary.inProgressCount?.toString() ?? '—',
      ),
      (
        'attendance.overview.status.late'.tr(),
        summary.lateCount?.toString() ?? '—',
      ),
      (
        'attendance.overview.status.absent'.tr(),
        summary.absentCount?.toString() ?? '—',
      ),
      (
        'attendance.overview.status.leave'.tr(),
        summary.leaveCount?.toString() ?? '—',
      ),
      (
        'attendance.overview.status.permission'.tr(),
        summary.permissionCount?.toString() ?? '—',
      ),
      if (data.isEmployeeSpecific && workHours != null)
        (
          'attendance.overview.workHours'.tr(),
          '${workHours.toStringAsFixed(2)} h',
        ),
    ];

    return pw.Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items
          .map(
            ((String, String) item) => pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: pw.BoxDecoration(
                color: _surfaceTint,
                border: pw.Border.all(color: _border),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisSize: pw.MainAxisSize.min,
                children: <pw.Widget>[
                  pw.Text(
                    item.$1,
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: _textSecondary,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    item.$2,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: _primary,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(growable: false),
    );
  }

  static pw.Widget _buildEmptyRecordsBox() {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        color: _surfaceTint,
        border: pw.Border.all(color: _border),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Center(
        child: pw.Text(
          'attendance.overview.noData'.tr(),
          style: const pw.TextStyle(fontSize: 10, color: _textSecondary),
        ),
      ),
    );
  }

  static pw.Widget _buildEmployeeSummaryTable({
    required List<AttendanceEmployeeReportRow> rows,
    required bool isRtl,
  }) {
    final bool includeInProgress = rows.any(
      (AttendanceEmployeeReportRow row) => row.inProgressCount > 0,
    );
    final List<String> headers = <String>[
      'attendance.overview.employee'.tr(),
      'attendance.overview.status.present'.tr(),
      if (includeInProgress) 'attendance.overview.status.in_progress'.tr(),
      'attendance.overview.status.late'.tr(),
      'attendance.overview.status.absent'.tr(),
      'attendance.overview.status.leave'.tr(),
      'attendance.overview.status.permission'.tr(),
      'attendance.overview.summary.delay'.tr(),
      'attendance.overview.workHours'.tr(),
    ];

    final List<pw.TableRow> tableRows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _brandNavy),
        children: (isRtl ? headers.reversed : headers)
            .map(
              (String header) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 7,
                ),
                child: pw.Text(
                  header,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    ];

    for (int i = 0; i < rows.length; i++) {
      final AttendanceEmployeeReportRow row = rows[i];
      final List<String> cells = <String>[
        _recordEmployeeCell(row.employee),
        row.presentCount.toString(),
        if (includeInProgress) row.inProgressCount.toString(),
        row.lateCount.toString(),
        row.absentCount.toString(),
        row.leaveCount.toString(),
        row.permissionCount.toString(),
        _formatAggregatedDelay(row.totalDelayMinutes),
        row.hasWorkMinutes
            ? '${(row.totalWorkMinutes / 60).toStringAsFixed(2)} h'
            : '—',
      ];

      tableRows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: i.isOdd ? _surfaceTint : PdfColors.white,
          ),
          children: (isRtl ? cells.reversed : cells)
              .map(
                (String value) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 6,
                  ),
                  child: pw.Text(
                    value,
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      color: _textPrimary,
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.6),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: tableRows,
    );
  }

  static String _formatAggregatedDelay(int totalMinutes) {
    if (totalMinutes <= 0) return '0';
    if (totalMinutes < 60) {
      return '$totalMinutes ${'attendance.overview.minutes'.tr()}';
    }
    final int hours = totalMinutes ~/ 60;
    final int minutes = totalMinutes % 60;
    return 'attendance.duration'.tr(
      namedArgs: <String, String>{
        'hours': hours.toString(),
        'minutes': minutes.toString().padLeft(2, '0'),
      },
    );
  }

  static pw.Widget _buildRecordsTable({
    required List<AttendanceOverviewRecordEntity> records,
    required bool employeeSpecific,
    required String languageCode,
    required String localeTag,
    required bool isRtl,
  }) {
    final List<String> headers = <String>[
      'requests.date'.tr(),
      if (!employeeSpecific) 'attendance.overview.employee'.tr(),
      'attendance.overview.statusFilter'.tr(),
      'attendance.overview.checkIn'.tr(),
      'attendance.overview.checkOut'.tr(),
      'attendance.overview.delay'.tr(),
      'attendance.overview.workHours'.tr(),
    ];

    final List<pw.TableRow> rows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _brandNavy),
        children: (isRtl ? headers.reversed : headers)
            .map(
              (String header) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 7,
                ),
                child: pw.Text(
                  header,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    ];

    for (int i = 0; i < records.length; i++) {
      final AttendanceOverviewRecordEntity record = records[i];
      final List<String> cells = <String>[
        record.date ?? '—',
        if (!employeeSpecific) _recordEmployeeCell(record.employee),
        'attendance.overview.status.${record.status ?? 'all'}'.tr(),
        _checkTime(record.checkIn, record.checkInTime, localeTag),
        _checkTime(record.checkOut, record.checkOutTime, localeTag),
        _recordDelayLabel(record, languageCode),
        _workHoursLabel(record),
      ];

      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: i.isOdd ? _surfaceTint : PdfColors.white,
          ),
          children: (isRtl ? cells.reversed : cells)
              .map(
                (String value) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 6,
                  ),
                  child: pw.Text(
                    value,
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      color: _textPrimary,
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.6),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: rows,
    );
  }

  static pw.Widget _buildFooter(
    pw.Context context, {
    required String generatedLabel,
  }) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _border)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(
            'Serv5 Hub — $generatedLabel',
            style: const pw.TextStyle(fontSize: 8, color: _textSecondary),
          ),
          pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: _brandNavy,
            ),
          ),
        ],
      ),
    );
  }

  static String _employeeLabel(AttendanceOverviewEmployeeEntity? employee) {
    if (employee == null) return 'attendance.overview.allEmployees'.tr();
    final String name = employee.name?.trim() ?? '';
    final String code = employee.employeeCode?.trim() ?? '';
    if (name.isNotEmpty && code.isNotEmpty) return '$name ($code)';
    if (name.isNotEmpty) return name;
    if (code.isNotEmpty) return code;
    return 'attendance.overview.allEmployees'.tr();
  }

  static String _recordEmployeeCell(AttendanceOverviewEmployeeEntity employee) {
    final String name = employee.name?.trim() ?? '';
    final String code = employee.employeeCode?.trim() ?? '';
    if (name.isNotEmpty && code.isNotEmpty) return '$name\n$code';
    if (name.isNotEmpty) return name;
    if (code.isNotEmpty) return code;
    return '—';
  }

  static String _summaryDelayLabel(
    AttendanceOverviewSummaryEntity summary,
    String languageCode,
  ) {
    final String? localized = summary.delayDetails?.localized(languageCode);
    if (localized != null && localized.isNotEmpty) return localized;
    final String? delayFormatted = summary.delayFormatted?.trim();
    if (delayFormatted != null && delayFormatted.isNotEmpty) {
      return delayFormatted;
    }
    final String? formatted = summary.formattedDelayTime?.trim();
    if (formatted != null && formatted.isNotEmpty) return formatted;
    final int? minutes = summary.totalDelayMinutes;
    if (minutes == null) return '—';
    return '$minutes ${'attendance.overview.minutes'.tr()}';
  }

  static String _recordDelayLabel(
    AttendanceOverviewRecordEntity record,
    String languageCode,
  ) {
    final String? localized = record.delayDetails?.localized(languageCode);
    if (localized != null && localized.isNotEmpty) return localized;
    final String? formatted = record.delayFormatted?.trim();
    if (formatted != null && formatted.isNotEmpty) return formatted;
    if (record.delayMinutes == null) return '—';
    return '${record.delayMinutes} ${'attendance.overview.minutes'.tr()}';
  }

  static String _checkTime(
    String? displayValue,
    String? timestamp,
    String localeTag,
  ) {
    final String? display = displayValue?.trim();
    if (display != null && display.isNotEmpty) return display;
    final DateTime? dateTime = DateTime.tryParse(timestamp ?? '');
    return dateTime == null ? '—' : DateFormat.jm(localeTag).format(dateTime);
  }

  static String _workHoursLabel(AttendanceOverviewRecordEntity record) {
    final double? hours =
        record.workHours ??
        (record.workMinutes == null ? null : record.workMinutes! / 60) ??
        record.hourlyDetails?.totalHours ??
        (record.hourlyDetails?.totalMinutes == null
            ? null
            : record.hourlyDetails!.totalMinutes! / 60);
    return hours == null ? '—' : '${hours.toStringAsFixed(2)} h';
  }
}

class _EmployeeAccumulator {
  _EmployeeAccumulator(this.employee);

  final AttendanceOverviewEmployeeEntity employee;
  int presentCount = 0;
  int inProgressCount = 0;
  int lateCount = 0;
  int absentCount = 0;
  int leaveCount = 0;
  int permissionCount = 0;
  int totalDelayMinutes = 0;
  int totalWorkMinutes = 0;
  bool hasWorkMinutes = false;

  void add(AttendanceOverviewRecordEntity record) {
    switch (record.status) {
      case 'present':
        presentCount++;
      case 'in_progress':
        inProgressCount++;
      case 'late':
        lateCount++;
      case 'absent':
        absentCount++;
      case 'leave':
        leaveCount++;
      case 'permission':
        permissionCount++;
    }

    final int? delay = record.delayMinutes ?? record.delayDetails?.totalMinutes;
    if (delay != null && delay > 0) {
      totalDelayMinutes += delay;
    }

    final int? workMinutes =
        record.workMinutes ??
        record.hourlyDetails?.totalMinutes ??
        (record.workHours == null ? null : (record.workHours! * 60).round()) ??
        (record.hourlyDetails?.totalHours == null
            ? null
            : (record.hourlyDetails!.totalHours! * 60).round());
    if (workMinutes != null) {
      totalWorkMinutes += workMinutes;
      hasWorkMinutes = true;
    }
  }

  AttendanceEmployeeReportRow build() => AttendanceEmployeeReportRow(
    employee: employee,
    presentCount: presentCount,
    inProgressCount: inProgressCount,
    lateCount: lateCount,
    absentCount: absentCount,
    leaveCount: leaveCount,
    permissionCount: permissionCount,
    totalDelayMinutes: totalDelayMinutes,
    totalWorkMinutes: totalWorkMinutes,
    hasWorkMinutes: hasWorkMinutes,
  );
}
