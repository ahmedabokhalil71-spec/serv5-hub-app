import '../../domain/entities/requests_entity.dart';

class RequestsPageModel {
  const RequestsPageModel({
    required this.requests,
    required this.balanceCard,
    required this.balances,
    required this.filterOptions,
    required this.pagination,
  });

  factory RequestsPageModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> meta = _map(json['meta']);
    final dynamic rawData = json['data'];
    final Map<String, dynamic> dataMap = _map(rawData);
    final List<dynamic> rows = rawData is List
        ? rawData
        : _list(dataMap['data']);
    final Map<String, dynamic> rawOptions = _map(meta['filter_options']);
    final Map<String, dynamic> metaPagination = _map(meta['pagination']);
    final Map<String, dynamic> effectivePagination = metaPagination.isNotEmpty
        ? metaPagination
        : dataMap;

    return RequestsPageModel(
      requests: rows
          .whereType<Map>()
          .map(
            (Map value) =>
                RequestModel.fromJson(Map<String, dynamic>.from(value)),
          )
          .toList(growable: false),
      balanceCard: meta['balance_card'] is Map
          ? LeaveBalanceCardModel.fromJson(_map(meta['balance_card']))
          : null,
      balances: _list(meta['balances'])
          .whereType<Map>()
          .map(
            (Map value) =>
                LeaveBalanceModel.fromJson(Map<String, dynamic>.from(value)),
          )
          .toList(growable: false),
      filterOptions: RequestFilterOptionsModel(
        statuses: _list(rawOptions['statuses'])
            .whereType<Map>()
            .map(
              (Map value) => RequestFilterOptionModel.fromJson(
                Map<String, dynamic>.from(value),
              ),
            )
            .toList(growable: false),
        requestTypes: _list(rawOptions['request_types'])
            .whereType<Map>()
            .map(
              (Map value) => RequestFilterOptionModel.fromJson(
                Map<String, dynamic>.from(value),
              ),
            )
            .toList(growable: false),
        leaveTypes: _list(rawOptions['leave_types'])
            .whereType<Map>()
            .map(
              (Map value) =>
                  LeaveTypeModel.fromJson(Map<String, dynamic>.from(value)),
            )
            .toList(growable: false),
      ),
      pagination: RequestsPaginationModel.fromJson(effectivePagination),
    );
  }

  final List<RequestModel> requests;
  final LeaveBalanceCardModel? balanceCard;
  final List<LeaveBalanceModel> balances;
  final RequestFilterOptionsModel filterOptions;
  final RequestsPaginationModel pagination;

  RequestsPageEntity toEntity() => RequestsPageEntity(
    requests: requests.map((RequestModel item) => item.toEntity()).toList(),
    balanceCard: balanceCard?.toEntity(),
    balances: balances
        .map((LeaveBalanceModel item) => item.toEntity())
        .toList(),
    filterOptions: filterOptions.toEntity(),
    pagination: pagination.toEntity(),
  );
}

class RequestModel {
  const RequestModel({
    this.id,
    this.uuid,
    this.title,
    this.titleAr,
    this.titleEn,
    this.typeName,
    this.typeNameAr,
    this.typeNameEn,
    this.requestType,
    this.status,
    this.statusLabelAr,
    this.statusLabelEn,
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.dateRange,
    this.dateRangeAr,
    this.duration,
    this.durationUnit,
    this.durationLabel,
    this.durationLabelAr,
    this.submittedDate,
    this.submittedLabel,
    this.formattedSubtitle,
    this.submittedDateAr,
    this.submittedDateEn,
    this.reason,
    this.statusColor,
    this.statusBackground,
  });

  factory RequestModel.fromJson(Map<String, dynamic> json) => RequestModel(
    id: _integer(json['id']),
    uuid: _string(json['uuid']),
    title: _string(json['title']),
    titleAr: _string(json['title_ar']),
    titleEn: _string(json['title_en']),
    typeName: _string(json['type_name']),
    typeNameAr: _string(json['type_name_ar']),
    typeNameEn: _string(json['type_name_en']),
    requestType: _string(json['request_type']),
    status: _string(json['status']),
    statusLabelAr: _string(json['status_label_ar']),
    statusLabelEn:
        _string(json['status_label_en']) ?? _string(json['status_label']),
    startDate: _string(json['start_date']),
    endDate: _string(json['end_date']),
    startTime: _string(json['start_time']),
    endTime: _string(json['end_time']),
    dateRange: _string(json['date_range']),
    dateRangeAr: _string(json['date_range_ar']),
    duration: _number(json['duration']),
    durationUnit: _string(json['duration_unit']),
    durationLabel: _string(json['duration_label']),
    durationLabelAr: _string(json['duration_label_ar']),
    submittedDate: _string(json['submitted_date']),
    submittedDateAr: _string(json['submitted_date_ar']),
    submittedDateEn: _string(json['submitted_date_en']),
    submittedLabel: _string(json['submitted_label']),
    formattedSubtitle: _string(json['formatted_subtitle']),
    reason: _string(json['reason']),
    statusColor: _string(json['status_color']),
    statusBackground: _string(json['status_bg']),
  );

  final int? id;
  final String? uuid;
  final String? title;
  final String? titleAr;
  final String? titleEn;
  final String? typeName;
  final String? typeNameAr;
  final String? typeNameEn;
  final String? requestType;
  final String? status;
  final String? statusLabelAr;
  final String? statusLabelEn;
  final String? startDate;
  final String? endDate;
  final String? startTime;
  final String? endTime;
  final String? dateRange;
  final String? dateRangeAr;
  final num? duration;
  final String? durationUnit;
  final String? durationLabel;
  final String? durationLabelAr;
  final String? submittedDate;
  final String? submittedLabel;
  final String? formattedSubtitle;
  final String? submittedDateAr;
  final String? submittedDateEn;
  final String? reason;
  final String? statusColor;
  final String? statusBackground;

  RequestEntity toEntity() => RequestEntity(
    id: id,
    uuid: uuid,
    title: title,
    titleAr: titleAr,
    titleEn: titleEn,
    typeName: typeName,
    typeNameAr: typeNameAr,
    typeNameEn: typeNameEn,
    requestType: requestType,
    status: status,
    statusLabelAr: statusLabelAr,
    statusLabelEn: statusLabelEn,
    startDate: startDate,
    endDate: endDate,
    startTime: startTime,
    endTime: endTime,
    dateRange: dateRange,
    dateRangeAr: dateRangeAr,
    duration: duration,
    durationUnit: durationUnit,
    durationLabel: durationLabel,
    durationLabelAr: durationLabelAr,
    submittedDate: submittedDate,
    submittedLabel: submittedLabel,
    formattedSubtitle: formattedSubtitle,
    submittedDateAr: submittedDateAr,
    submittedDateEn: submittedDateEn,
    reason: reason,
    statusColor: statusColor,
    statusBackground: statusBackground,
  );
}

class LeaveBalanceCardModel {
  const LeaveBalanceCardModel({
    this.leaveTypeId,
    this.leaveTypeName,
    this.leaveTypeNameAr,
    this.leaveTypeNameEn,
    this.availableDays,
    this.usedDays,
    this.totalAllowance,
    this.progress,
    this.availableLabel,
    this.usedLabel,
    this.allowanceLabel,
    this.formattedSummary,
  });

  factory LeaveBalanceCardModel.fromJson(Map<String, dynamic> json) =>
      LeaveBalanceCardModel(
        leaveTypeId: _integer(json['leave_type_id']),
        leaveTypeName: _string(json['leave_type_name']),
        leaveTypeNameAr: _string(json['leave_type_name_ar']),
        leaveTypeNameEn: _string(json['leave_type_name_en']),
        availableDays: _number(json['available_days']),
        usedDays: _number(json['used_days']),
        totalAllowance: _number(json['total_allowance']),
        progress: _progressValue(
          _number(json['progress']) ?? _number(json['usage_percentage']),
        ),
        availableLabel: _string(json['available_label']),
        usedLabel: _string(json['used_label']),
        allowanceLabel: _string(json['allowance_label']),
        formattedSummary: _string(json['formatted_summary']),
      );

  final int? leaveTypeId;
  final String? leaveTypeName;
  final String? leaveTypeNameAr;
  final String? leaveTypeNameEn;
  final num? availableDays;
  final num? usedDays;
  final num? totalAllowance;
  final double? progress;
  final String? availableLabel;
  final String? usedLabel;
  final String? allowanceLabel;
  final String? formattedSummary;

  LeaveBalanceCardEntity toEntity() => LeaveBalanceCardEntity(
    leaveTypeId: leaveTypeId,
    leaveTypeName: leaveTypeName,
    leaveTypeNameAr: leaveTypeNameAr,
    leaveTypeNameEn: leaveTypeNameEn,
    availableDays: availableDays,
    usedDays: usedDays,
    totalAllowance: totalAllowance,
    progress: progress,
    availableLabel: availableLabel,
    usedLabel: usedLabel,
    allowanceLabel: allowanceLabel,
    formattedSummary: formattedSummary,
  );
}

class LeaveBalanceModel {
  const LeaveBalanceModel({
    this.leaveTypeId,
    this.leaveTypeName,
    this.leaveTypeNameAr,
    this.leaveTypeNameEn,
    this.availableDays,
    this.usedDays,
    this.totalAllowance,
    this.bannerMessageAr,
    this.bannerMessageEn,
  });

  factory LeaveBalanceModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> leaveType = _map(json['leave_type']);
    return LeaveBalanceModel(
      leaveTypeId: _integer(json['leave_type_id']) ?? _integer(leaveType['id']),
      leaveTypeName:
          _string(json['leave_type_name']) ?? _string(leaveType['name']),
      leaveTypeNameAr:
          _string(json['leave_type_name_ar']) ?? _string(leaveType['name_ar']),
      leaveTypeNameEn:
          _string(json['leave_type_name_en']) ?? _string(leaveType['name_en']),
      availableDays:
          _number(json['available_days']) ?? _number(json['remaining_balance']),
      usedDays: _number(json['used_days']) ?? _number(json['used_balance']),
      totalAllowance:
          _number(json['total_allowance']) ?? _number(json['total_balance']),
      bannerMessageAr: _string(json['banner_message_ar']),
      bannerMessageEn: _string(json['banner_message_en']),
    );
  }

  final int? leaveTypeId;
  final String? leaveTypeName;
  final String? leaveTypeNameAr;
  final String? leaveTypeNameEn;
  final num? availableDays;
  final num? usedDays;
  final num? totalAllowance;
  final String? bannerMessageAr;
  final String? bannerMessageEn;

  LeaveBalanceEntity toEntity() => LeaveBalanceEntity(
    leaveTypeId: leaveTypeId,
    leaveTypeName: leaveTypeName,
    leaveTypeNameAr: leaveTypeNameAr,
    leaveTypeNameEn: leaveTypeNameEn,
    availableDays: availableDays,
    usedDays: usedDays,
    totalAllowance: totalAllowance,
    bannerMessageAr: bannerMessageAr,
    bannerMessageEn: bannerMessageEn,
  );
}

class RequestFilterOptionsModel {
  const RequestFilterOptionsModel({
    required this.statuses,
    required this.requestTypes,
    required this.leaveTypes,
  });

  final List<RequestFilterOptionModel> statuses;
  final List<RequestFilterOptionModel> requestTypes;
  final List<LeaveTypeModel> leaveTypes;

  RequestFilterOptionsEntity toEntity() => RequestFilterOptionsEntity(
    statuses: statuses
        .map((RequestFilterOptionModel option) => option.toEntity())
        .toList(),
    requestTypes: requestTypes
        .map((RequestFilterOptionModel option) => option.toEntity())
        .toList(),
    leaveTypes: leaveTypes
        .map((LeaveTypeModel type) => type.toEntity())
        .toList(),
  );
}

class RequestFilterOptionModel {
  const RequestFilterOptionModel({
    required this.key,
    this.label,
    this.labelAr,
    this.labelEn,
  });

  factory RequestFilterOptionModel.fromJson(Map<String, dynamic> json) =>
      RequestFilterOptionModel(
        key: _string(json['key']) ?? '',
        label: _string(json['label']),
        labelAr: _string(json['label_ar']),
        labelEn: _string(json['label_en']),
      );

  final String key;
  final String? label;
  final String? labelAr;
  final String? labelEn;

  RequestFilterOptionEntity toEntity() => RequestFilterOptionEntity(
    key: key,
    label: label,
    labelAr: labelAr,
    labelEn: labelEn,
  );
}

class LeaveTypeModel {
  const LeaveTypeModel({
    required this.id,
    this.name,
    this.nameAr,
    this.nameEn,
    this.type,
    this.isHourly = false,
    this.bannerMessageAr,
    this.bannerMessageEn,
  });

  factory LeaveTypeModel.fromJson(Map<String, dynamic> json) => LeaveTypeModel(
    id: _integer(json['id']) ?? 0,
    name: _string(json['name']),
    nameAr: _string(json['name_ar']),
    nameEn: _string(json['name_en']),
    type: _string(json['type']),
    isHourly: json['is_hourly'] == true || _string(json['type']) == 'hourly',
    bannerMessageAr: _string(json['banner_message_ar']),
    bannerMessageEn: _string(json['banner_message_en']),
  );

  final int id;
  final String? name;
  final String? nameAr;
  final String? nameEn;
  final String? type;
  final bool isHourly;
  final String? bannerMessageAr;
  final String? bannerMessageEn;

  LeaveTypeEntity toEntity() => LeaveTypeEntity(
    id: id,
    name: name,
    nameAr: nameAr,
    nameEn: nameEn,
    type: type,
    isHourly: isHourly,
    bannerMessageAr: bannerMessageAr,
    bannerMessageEn: bannerMessageEn,
  );
}

class RequestsPaginationModel {
  const RequestsPaginationModel({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  factory RequestsPaginationModel.fromJson(Map<String, dynamic> json) =>
      RequestsPaginationModel(
        currentPage: _integer(json['current_page']) ?? 1,
        lastPage: _integer(json['last_page']) ?? 1,
        perPage: _integer(json['per_page']) ?? 15,
        total: _integer(json['total']) ?? 0,
      );

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  RequestsPaginationEntity toEntity() => RequestsPaginationEntity(
    currentPage: currentPage,
    lastPage: lastPage,
    perPage: perPage,
    total: total,
  );
}

class RequestSubmissionModel {
  const RequestSubmissionModel({required this.message, required this.request});

  factory RequestSubmissionModel.fromJson(Map<String, dynamic> json) {
    final dynamic rawData = json['data'];
    final Map<String, dynamic> data = _map(rawData);
    final dynamic nestedData = data['data'];
    final Map<String, dynamic> requestJson = nestedData is Map
        ? Map<String, dynamic>.from(nestedData)
        : data;
    return RequestSubmissionModel(
      message: _string(json['message']),
      request: requestJson.isEmpty ? null : RequestModel.fromJson(requestJson),
    );
  }

  final String? message;
  final RequestModel? request;

  RequestSubmissionEntity toEntity() =>
      RequestSubmissionEntity(message: message, request: request?.toEntity());
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<dynamic> _list(dynamic value) => value is List ? value : const <dynamic>[];

String? _string(dynamic value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

int? _integer(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return value is String ? int.tryParse(value) : null;
}

num? _number(dynamic value) {
  if (value is num) return value;
  return value is String ? num.tryParse(value) : null;
}

double? _progressValue(num? value) {
  if (value == null) return null;
  final double normalized = value > 1 ? value / 100 : value.toDouble();
  return normalized.clamp(0, 1).toDouble();
}
