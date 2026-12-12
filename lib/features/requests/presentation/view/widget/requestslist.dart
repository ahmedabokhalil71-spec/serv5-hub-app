import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';

class RequestsList extends StatelessWidget {
  const RequestsList({
    required this.requests,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
    super.key,
  });

  final List<RequestEntity> requests;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 35.h),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: context.colors.border),
        ),
        child: Column(
          children: <Widget>[
            Icon(
              Icons.inbox_outlined,
              size: 35.r,
              color: context.colors.textSecondary,
            ),
            SizedBox(height: 10.h),
            Text(
              'requests.noRequests'.tr(),
              style: FontStyles.sansMedium(
                context,
                fontSize: 14.sp,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final bool isArabic = context.locale.languageCode == 'ar';
    return Column(
      children: <Widget>[
        ...requests.asMap().entries.map((MapEntry<int, RequestEntity> entry) {
          final int index = entry.key;
          final RequestEntity request = entry.value;
          final String title = _localized(
            isArabic ? request.titleAr : request.titleEn,
            isArabic ? request.typeNameAr : request.typeNameEn,
            request.title ?? request.typeName,
            request.requestType == 'permission'
                ? 'requests.permission'.tr()
                : 'requests.leave'.tr(),
          );
          final String status = _localized(
            isArabic ? request.statusLabelAr : request.statusLabelEn,
            isArabic ? request.statusLabelEn : request.statusLabelAr,
            _statusTranslation(request.status),
            request.status ?? '',
          );
          final String date = _localized(
            isArabic ? request.dateRangeAr : null,
            request.dateRange,
            _dateRange(request),
            '',
          );
          final String duration = _localized(
            isArabic ? request.durationLabelAr : null,
            request.durationLabel,
            _duration(request, isArabic),
            '',
          );
          final String? submittedDate =
              (isArabic ? request.submittedDateAr : request.submittedDateEn) ??
              request.submittedDate;
          final String submitted = _localized(
            request.submittedLabel,
            submittedDate == null
                ? null
                : 'requests.submitted'.tr(
                    namedArgs: <String, String>{'date': submittedDate},
                  ),
            null,
            '',
          );
          final List<String> details = <String>[
            request.requestType == 'permission'
                ? 'requests.permission'.tr()
                : 'requests.leave'.tr(),
            if (date.isNotEmpty) date,
            if (request.startTime != null && request.endTime != null)
              'requests.timeRange'.tr(
                namedArgs: <String, String>{
                  'start': request.startTime!,
                  'end': request.endTime!,
                },
              ),
            if (duration.isNotEmpty) duration,
            if (submitted.isNotEmpty) submitted,
          ];

          final String itemKey =
              request.uuid ??
              (request.id != null ? '${request.id}' : 'idx_$index');
          return Padding(
            key: ValueKey<String>(itemKey),
            padding: EdgeInsets.only(bottom: 12.h),
            child: Container(
              width: double.infinity,
              padding: EdgeInsetsDirectional.fromSTEB(15.w, 17.h, 15.w, 17.h),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(color: context.colors.border, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FontStyles.sansBold(
                            context,
                            fontSize: 15.sp,
                            color: context.colors.onBackground,
                          ),
                        ),
                        if (details.isNotEmpty) ...<Widget>[
                          SizedBox(height: 5.h),
                          Text(
                            details.join(' · '),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: FontStyles.sansRegular(
                              context,
                              fontSize: 11.sp,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ],
                        if (request.reason?.isNotEmpty == true) ...<Widget>[
                          SizedBox(height: 6.h),
                          Text(
                            request.reason!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: FontStyles.sansRegular(
                              context,
                              fontSize: 12.sp,
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Container(
                    constraints: BoxConstraints(minWidth: 78.w),
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 11.h,
                    ),
                    decoration: BoxDecoration(
                      color: _statusColor(
                        request.statusBackground,
                        context.colors.warningTint,
                      ),
                      borderRadius: BorderRadius.circular(13.r),
                    ),
                    child: Text(
                      status,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: FontStyles.sansSemiBold(
                        context,
                        fontSize: 11.sp,
                        color: _statusColor(
                          request.statusColor,
                          _defaultStatusColor(request.status, context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        if (hasMore)
          Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: TextButton(
              onPressed: isLoadingMore ? null : onLoadMore,
              child: isLoadingMore
                  ? SizedBox(
                      width: 20.r,
                      height: 20.r,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('requests.loadMore'.tr()),
            ),
          ),
      ],
    );
  }
}

String _localized(
  String? preferred,
  String? alternate,
  String? fallback,
  String finalValue,
) {
  for (final String? value in <String?>[preferred, alternate, fallback]) {
    if (value != null && value.trim().isNotEmpty) return value.trim();
  }
  return finalValue;
}

String? _statusTranslation(String? status) {
  if (status == null || status.isEmpty) return null;
  const Map<String, String> translations = <String, String>{
    'pending': 'requests.pending',
    'approved': 'requests.approved',
    'rejected': 'requests.rejected',
  };
  final String? key = translations[status];
  return key?.tr();
}

String? _dateRange(RequestEntity request) {
  final String? start = request.startDate;
  final String? end = request.endDate;
  if (start == null) return null;
  if (end == null || start == end) return start;
  return '$start – $end';
}

String? _duration(RequestEntity request, bool isArabic) {
  final num? value = request.duration;
  if (value == null) return null;
  final String unit = request.durationUnit == 'hours'
      ? 'requests.hours'
      : 'requests.days';
  return '${_displayNumber(value, isArabic)} ${unit.tr()}';
}

String _displayNumber(num value, bool isArabic) {
  final String text = value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
  if (!isArabic) return text;
  return text.replaceAllMapped(
    RegExp(r'\d'),
    (Match match) => String.fromCharCode(match[0]!.codeUnitAt(0) + 1584),
  );
}

Color _statusColor(String? value, Color fallback) {
  if (value == null) return fallback;
  final String normalized = value.replaceFirst('#', '');
  final int? color = int.tryParse(
    normalized.length == 6 ? 'FF$normalized' : normalized,
    radix: 16,
  );
  return color == null ? fallback : Color(color);
}

Color _defaultStatusColor(String? status, BuildContext context) {
  switch (status) {
    case 'pending':
      return context.colors.warning;
    case 'approved':
      return context.colors.success;
    default:
      return context.colors.textSecondary;
  }
}
