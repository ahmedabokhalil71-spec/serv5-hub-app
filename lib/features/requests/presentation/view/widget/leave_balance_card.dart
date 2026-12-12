import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';

class LeaveBalanceCard extends StatelessWidget {
  const LeaveBalanceCard({
    required this.balanceCard,
    required this.balances,
    super.key,
  });

  final LeaveBalanceCardEntity? balanceCard;
  final List<LeaveBalanceEntity> balances;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final LeaveBalanceEntity? featuredBalance = _featuredBalance;
    final num? available =
        balanceCard?.availableDays ?? featuredBalance?.availableDays;
    final num? used = balanceCard?.usedDays ?? featuredBalance?.usedDays;
    final num? allowance =
        balanceCard?.totalAllowance ?? featuredBalance?.totalAllowance;
    final double progress =
        (balanceCard?.progress ?? _progress(used, allowance))
            .clamp(0, 1)
            .toDouble();
    final bool isArabic = context.locale.languageCode == 'ar';

    return Container(
      width: double.infinity,
      padding: EdgeInsetsDirectional.fromSTEB(18.w, 18.h, 18.w, 19.h),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border, width: 1),
        borderRadius: BorderRadius.circular(23.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'requests.leaveBalance'.tr(),
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 16.sp,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Flexible(
                child: Text(
                  _localized(
                    isArabic
                        ? balanceCard?.leaveTypeNameAr ??
                              featuredBalance?.leaveTypeNameAr
                        : balanceCard?.leaveTypeNameEn ??
                              featuredBalance?.leaveTypeNameEn,
                    balanceCard?.leaveTypeName ??
                        featuredBalance?.leaveTypeName ??
                        'requests.annualLeave'.tr(),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: FontStyles.sansSemiBold(
                    context,
                    fontSize: 12.sp,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 19.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                available == null ? '—' : _number(available),
                style: FontStyles.sansBold(
                  context,
                  fontSize: 42.sp,
                  color: colors.onBackground,
                  height: 1,
                ),
              ),
              SizedBox(width: 9.w),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 5.h),
                  child: Text(
                    'requests.daysAvailable'.tr(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: FontStyles.sansRegular(
                      context,
                      fontSize: 14.sp,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(20.r),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7.h,
              backgroundColor: colors.border,
              valueColor: AlwaysStoppedAnimation<Color>(colors.onBackground),
            ),
          ),
          SizedBox(height: 9.h),
          Text(
            'requests.leaveUsage'.tr(
              namedArgs: <String, String>{
                'used': used == null ? '—' : _number(used),
                'total': allowance == null ? '—' : _number(allowance),
              },
            ),
            style: FontStyles.sansRegular(
              context,
              fontSize: 13.sp,
              color: colors.textSecondary,
            ),
          ),
          if (balances.isNotEmpty) ...<Widget>[
            SizedBox(height: 16.h),
            Divider(height: 1, color: colors.border),
            SizedBox(height: 10.h),
            ...balances.map(
              (LeaveBalanceEntity balance) => Padding(
                padding: EdgeInsets.symmetric(vertical: 5.h),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _localized(
                          isArabic
                              ? balance.leaveTypeNameAr
                              : balance.leaveTypeNameEn,
                          balance.leaveTypeName ?? '',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FontStyles.sansMedium(
                          context,
                          fontSize: 12.sp,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      '${balance.availableDays == null ? '—' : _number(balance.availableDays!)} '
                      '${'requests.daysAvailable'.tr()}',
                      style: FontStyles.sansRegular(
                        context,
                        fontSize: 12.sp,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  LeaveBalanceEntity? get _featuredBalance {
    final int? featuredId = balanceCard?.leaveTypeId;
    for (final LeaveBalanceEntity balance in balances) {
      if (featuredId != null && balance.leaveTypeId == featuredId) {
        return balance;
      }
    }
    return balances.isEmpty ? null : balances.first;
  }
}

double _progress(num? used, num? total) {
  if (used == null || total == null || total <= 0) return 0;
  return (used / total).clamp(0, 1).toDouble();
}

String _number(num value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();

String _localized(String? preferred, String fallback) =>
    preferred != null && preferred.trim().isNotEmpty
    ? preferred.trim()
    : fallback;
