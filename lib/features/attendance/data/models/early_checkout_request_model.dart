import '../../domain/entities/early_checkout_request_entity.dart';

class EarlyCheckoutRequestModel {
  const EarlyCheckoutRequestModel(this.entity);

  static const Set<String> _decisionStatuses = <String>{
    'pending',
    'approved',
    'rejected',
    'requested',
    'waiting',
  };

  factory EarlyCheckoutRequestModel.fromJson(
    Map<String, dynamic> json, {
    String? defaultStatus,
  }) {
    final Map<String, dynamic> employee = _map(
      json['employee'] ?? json['user'],
    );
    final Map<String, dynamic> branch = _map(
      json['branch'] ?? employee['branch'],
    );
    final Map<String, dynamic> nested = _map(
      json['early_checkout'] ??
          json['early_checkout_request'] ??
          json['request'],
    );
    final Map<String, dynamic> workingCard = _map(json['working_card']);
    final String attendanceId =
        _idString(json['attendance_id']) ?? _idString(json['id']) ?? '';
    final String employeeName =
        _str(employee['name']) ?? _str(json['employee_name']) ?? '';

    final String? topLevelStatus = _str(json['status']);
    final String? normalizedTopLevelStatus =
        topLevelStatus != null &&
            _decisionStatuses.contains(topLevelStatus.toLowerCase())
        ? topLevelStatus.toLowerCase()
        : null;

    final String resolvedStatus =
        _str(nested['status']) ??
        _str(nested['early_checkout_status']) ??
        _str(workingCard['early_checkout_status']) ??
        _str(json['early_checkout_status']) ??
        _str(json['early_checkout_request_status']) ??
        _str(json['approval_status']) ??
        _str(json['decision_status']) ??
        _str(json['decision']) ??
        _boolStatus(nested['approved'] ?? json['early_checkout_approved']) ??
        normalizedTopLevelStatus ??
        (defaultStatus != null &&
                _decisionStatuses.contains(defaultStatus.toLowerCase())
            ? defaultStatus.toLowerCase()
            : 'pending');

    return EarlyCheckoutRequestModel(
      EarlyCheckoutRequestEntity(
        attendanceId: attendanceId,
        employeeName: employeeName,
        employeeCode:
            _str(employee['employee_code']) ??
            _str(employee['employee_number']) ??
            _str(json['employee_code']),
        branchName:
            _str(branch['name']) ??
            _str(employee['branch_name']) ??
            _str(json['branch_name']),
        date: _str(json['date']) ?? _str(json['attendance_date']),
        checkIn: _str(json['check_in']) ?? _str(json['check_in_time']),
        reason:
            _str(nested['reason']) ??
            _str(nested['request_reason']) ??
            _str(nested['note']) ??
            _str(json['early_checkout_reason']) ??
            _str(json['early_checkout_request_reason']) ??
            _str(json['reason']) ??
            _str(json['request_reason']) ??
            _str(json['note']),
        status: resolvedStatus,
        requestedAt:
            _str(nested['requested_at']) ??
            _str(nested['created_at']) ??
            _str(json['early_checkout_requested_at']) ??
            _str(json['requested_at']) ??
            _str(json['created_at']),
        decisionReason:
            _str(nested['decision_reason']) ??
            _str(nested['decision_note']) ??
            _str(json['decision_reason']) ??
            _str(json['early_checkout_decision_reason']),
      ),
    );
  }

  static List<EarlyCheckoutRequestEntity> listFromResponse(
    Map<String, dynamic> json, {
    String? defaultStatus,
  }) {
    final dynamic data = json['data'];
    final List<dynamic> rawList;
    if (data is List) {
      rawList = data;
    } else if (data is Map) {
      final Map<String, dynamic> dataMap = Map<String, dynamic>.from(data);
      final dynamic nested =
          dataMap['requests'] ?? dataMap['data'] ?? dataMap['items'];
      rawList = nested is List ? nested : const <dynamic>[];
    } else if (json['requests'] is List) {
      rawList = json['requests'] as List<dynamic>;
    } else {
      rawList = const <dynamic>[];
    }

    return rawList
        .whereType<Map>()
        .map(
          (Map item) => EarlyCheckoutRequestModel.fromJson(
            Map<String, dynamic>.from(item),
            defaultStatus: defaultStatus,
          ).toEntity(),
        )
        .where(
          (EarlyCheckoutRequestEntity item) => item.attendanceId.isNotEmpty,
        )
        .toList(growable: false);
  }

  final EarlyCheckoutRequestEntity entity;

  EarlyCheckoutRequestEntity toEntity() => entity;
}

String? _boolStatus(dynamic value) {
  if (value is! bool) return null;
  return value ? 'approved' : 'rejected';
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

String? _str(dynamic value) {
  if (value is! String) return null;
  final String trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? _idString(dynamic value) {
  if (value == null) return null;
  final String trimmed = value.toString().trim();
  return trimmed.isEmpty ? null : trimmed;
}
