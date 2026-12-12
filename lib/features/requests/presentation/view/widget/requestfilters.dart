// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:serv5_hub/core/theming/app_colors_extension.dart';
// import 'package:serv5_hub/core/theming/font_styles.dart';
// import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';

// class RequestFilters extends StatelessWidget {
//   const RequestFilters({
//     required this.statuses,
//     required this.requestTypes,
//     required this.selectedStatus,
//     required this.selectedRequestType,
//     required this.onStatusSelected,
//     required this.onRequestTypeSelected,
//     super.key,
//   });

//   final List<RequestFilterOptionEntity> statuses;
//   final List<RequestFilterOptionEntity> requestTypes;
//   final String selectedStatus;
//   final String selectedRequestType;
//   final ValueChanged<String> onStatusSelected;
//   final ValueChanged<String> onRequestTypeSelected;

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: <Widget>[
//         _FilterOptions(
//           options: statuses,
//           selectedKey: selectedStatus,
//           onSelected: onStatusSelected,
//         ),
//         if (requestTypes.isNotEmpty) ...<Widget>[
//           SizedBox(height: 8.h),
//           _FilterOptions(
//             options: requestTypes,
//             selectedKey: selectedRequestType,
//             onSelected: onRequestTypeSelected,
//           ),
//         ],
//       ],
//     );
//   }
// }

// class _FilterOptions extends StatelessWidget {
//   const _FilterOptions({
//     required this.options,
//     required this.selectedKey,
//     required this.onSelected,
//   });

//   final List<RequestFilterOptionEntity> options;
//   final String selectedKey;
//   final ValueChanged<String> onSelected;

//   @override
//   Widget build(BuildContext context) {
//     final AppColorsExtension colors = context.colors;
//     final bool isArabic = context.locale.languageCode == 'ar';

//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       physics: const BouncingScrollPhysics(),
//       child: Row(
//         children: options.map((RequestFilterOptionEntity option) {
//           final bool isSelected = selectedKey == option.key;
//           final String label = _filterLabel(option, isArabic);
//           return Padding(
//             padding: EdgeInsetsDirectional.only(end: 8.w),
//             child: Material(
//               color: isSelected ? colors.primary : colors.surface,
//               borderRadius: BorderRadius.circular(14.r),
//               child: InkWell(
//                 onTap: () => onSelected(option.key),
//                 borderRadius: BorderRadius.circular(14.r),
//                 child: Container(
//                   padding: EdgeInsets.symmetric(
//                     horizontal: 17.w,
//                     vertical: 12.h,
//                   ),
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(14.r),
//                     border: Border.all(
//                       color: isSelected ? colors.primary : colors.border,
//                       width: 1,
//                     ),
//                   ),
//                   child: Text(
//                     label,
//                     style: FontStyles.sansSemiBold(
//                       context,
//                       fontSize: 12.sp,
//                       color: isSelected ? colors.onPrimary : colors.textSecondary,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }
// }

// String _filterLabel(RequestFilterOptionEntity option, bool isArabic) {
//   final String? preferred = isArabic ? option.labelAr : option.labelEn;
//   final String? label = preferred ?? option.label;
//   if (label != null && label.trim().isNotEmpty) return label;

//   const Map<String, String> translations = <String, String>{
//     'all': 'requests.all',
//     'pending': 'requests.pending',
//     'approved': 'requests.approved',
//     'rejected': 'requests.rejected',
//     'leave': 'requests.leave',
//     'permission': 'requests.permission',
//   };
//   return translations[option.key]?.tr() ?? option.key;
// }

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/theming/font_styles.dart';
import 'package:serv5_hub/features/requests/domain/entities/requests_entity.dart';

class RequestFilters extends StatelessWidget {
  const RequestFilters({
    required this.statuses,
    required this.requestTypes,
    required this.selectedStatus,
    required this.selectedRequestType,
    required this.onStatusSelected,
    required this.onRequestTypeSelected,
    super.key,
  });

  final List<RequestFilterOptionEntity> statuses;
  final List<RequestFilterOptionEntity> requestTypes;
  final String selectedStatus;
  final String selectedRequestType;
  final ValueChanged<String> onStatusSelected;
  final ValueChanged<String> onRequestTypeSelected;

  @override
  Widget build(BuildContext context) {
    const List<String> defaultKeys = <String>[
      'all',
      'pending',
      'approved',
      'rejected',
    ];
    final List<RequestFilterOptionEntity> filteredStatuses = statuses.where((
      option,
    ) {
      return defaultKeys.contains(option.key);
    }).toList();
    final List<RequestFilterOptionEntity> effectiveStatuses =
        filteredStatuses.isNotEmpty
        ? filteredStatuses
        : defaultKeys
              .map((String key) => RequestFilterOptionEntity(key: key))
              .toList(growable: false);

    return _FilterOptions(
      options: effectiveStatuses,
      selectedKey: selectedStatus,
      onSelected: onStatusSelected,
    );
  }
}

class _FilterOptions extends StatelessWidget {
  const _FilterOptions({
    required this.options,
    required this.selectedKey,
    required this.onSelected,
  });

  final List<RequestFilterOptionEntity> options;
  final String selectedKey;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final bool isArabic = context.locale.languageCode == 'ar';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: options.map((RequestFilterOptionEntity option) {
          final bool isSelected = selectedKey == option.key;
          final String label = _filterLabel(option, isArabic);

          return Padding(
            padding: EdgeInsetsDirectional.only(end: 8.w),
            child: Semantics(
              button: true,
              selected: isSelected,
              child: Material(
                color: isSelected ? colors.primary : colors.surface,
                borderRadius: BorderRadius.circular(14.r),
                child: InkWell(
                  onTap: () => onSelected(option.key),
                  borderRadius: BorderRadius.circular(14.r),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 17.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: isSelected ? colors.primary : colors.border,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      label,
                      style: FontStyles.sansSemiBold(
                        context,
                        fontSize: 12.sp,
                        color: isSelected
                            ? colors.onPrimary
                            : colors.textSecondary,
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

String _filterLabel(RequestFilterOptionEntity option, bool isArabic) {
  final String? preferred = isArabic ? option.labelAr : option.labelEn;
  final String? label = preferred ?? option.label;

  if (label != null && label.trim().isNotEmpty) return label;

  const Map<String, String> translations = <String, String>{
    'all': 'requests.all',
    'pending': 'requests.pending',
    'approved': 'requests.approved',
    'rejected': 'requests.rejected',
  };

  return translations[option.key]?.tr() ?? option.key;
}
