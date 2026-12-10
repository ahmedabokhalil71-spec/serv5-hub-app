import '../../domain/entities/current_user.dart';

class CurrentUserModel extends CurrentUser {
  const CurrentUserModel({
    required super.id,
    required super.employeeId,
    required super.email,
    required super.name,
    required super.role,
    required super.isActive,
    required super.profile,
    super.numericId,
    super.managedTeams,
    super.permissions,
    super.teamId,
    super.team,
  });

  factory CurrentUserModel.fromEntity(CurrentUser user) => CurrentUserModel(
    id: user.id,
    employeeId: user.employeeId,
    email: user.email,
    name: user.name,
    role: user.role,
    isActive: user.isActive,
    profile: user.profile,
    numericId: user.numericId,
    managedTeams: user.managedTeams,
    permissions: user.permissions,
    teamId: user.teamId,
    team: user.team,
  );

  factory CurrentUserModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> envelopeData = _map(json['data']) ?? json;
    final Map<String, dynamic> data =
        _map(envelopeData['user']) != null ||
            _map(envelopeData['profile']) != null ||
            envelopeData.containsKey('role')
        ? envelopeData
        : json;
    final Map<String, dynamic>? nestedUser = _map(data['user']);
    final bool isFlatUser = nestedUser == null && _looksLikeUser(data);
    final Map<String, dynamic> user =
        nestedUser ?? (isFlatUser ? data : const {});
    final Map<String, dynamic> profile =
        _map(data['profile']) ?? (isFlatUser ? data : const {});
    final Map<String, dynamic>? company = _map(profile['company']);
    final Map<String, dynamic>? branch = _map(profile['branch']);
    final Map<String, dynamic>? profileTeam =
        _map(profile['team']) ?? _map(user['team']);

    final String resolvedRole =
        _nullableString(data['role']) ??
        _nullableString(user['role']) ??
        _nullableString(user['type']) ??
        '';
    final Map<String, dynamic> resolvedPermissions =
        _map(data['permissions']) ??
        _map(user['permissions']) ??
        const <String, dynamic>{};

    return CurrentUserModel(
      id: user['id']?.toString() ?? '',
      employeeId:
          user['employee_id']?.toString() ??
          user['employeeId']?.toString() ??
          user['numeric_id']?.toString() ??
          user['id']?.toString() ??
          '',
      email: user['email']?.toString() ?? '',
      name: user['name']?.toString() ?? '',
      role: resolvedRole,
      isActive: _bool(user['is_active']),
      profile: CurrentUserProfile(
        phone:
            _nullableString(profile['phone']) ?? _nullableString(user['phone']),
        company: company == null
            ? null
            : Company(
                id: _int(company['id']),
                name: company['name']?.toString() ?? '',
                code: _nullableString(company['code']),
              ),
        branch: branch == null
            ? null
            : Branch(
                id: _int(branch['id']),
                name: branch['name']?.toString() ?? '',
              ),
        team: profileTeam == null
            ? null
            : TeamInfo(
                id: _int(profileTeam['id']),
                name: profileTeam['name']?.toString() ?? '',
              ),
        isDeviceBound: _bool(profile['is_device_bound']),
      ),
      numericId: _intOrNull(user['numeric_id']),
      managedTeams: user['managed_teams'] is List
          ? List<dynamic>.unmodifiable(user['managed_teams'] as List)
          : const <dynamic>[],
      permissions: resolvedPermissions,
      teamId:
          _nullableString(user['team_id']) ??
          _nullableString(profileTeam?['id']),
      team: profileTeam,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'role': role,
    'permissions': permissions,
    'user': <String, dynamic>{
      'id': id,
      'employee_id': employeeId,
      'email': email,
      'name': name,
      'role': role,
      'is_active': isActive,
      'numeric_id': numericId,
      'managed_teams': managedTeams,
      'permissions': permissions,
      'team_id': teamId,
      'team': team,
    },
    'profile': <String, dynamic>{
      'phone': profile.phone,
      'company': profile.company == null
          ? null
          : <String, dynamic>{
              'id': profile.company!.id,
              'name': profile.company!.name,
              'code': profile.company!.code,
            },
      'branch': profile.branch == null
          ? null
          : <String, dynamic>{
              'id': profile.branch!.id,
              'name': profile.branch!.name,
            },
      'team': profile.team == null
          ? null
          : <String, dynamic>{
              'id': profile.team!.id,
              'name': profile.team!.name,
            },
      'is_device_bound': profile.isDeviceBound,
    },
  };

  static Map<String, dynamic>? _map(dynamic value) {
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  static bool _looksLikeUser(Map<String, dynamic> json) =>
      json.containsKey('id') ||
      json.containsKey('email') ||
      json.containsKey('name') ||
      json.containsKey('employee_id');

  static String? _nullableString(dynamic value) {
    final String? stringValue = value?.toString().trim();
    return stringValue == null || stringValue.isEmpty ? null : stringValue;
  }

  static int _int(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int? _intOrNull(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static bool _bool(dynamic value) {
    if (value is bool) return value;
    return value?.toString().toLowerCase() == 'true';
  }
}
