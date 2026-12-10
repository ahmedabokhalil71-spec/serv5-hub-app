class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.employeeId,
    required this.email,
    required this.name,
    required this.role,
    required this.isActive,
    required this.profile,
    this.numericId,
    this.managedTeams = const <dynamic>[],
    this.permissions = const <String, dynamic>{},
    this.teamId,
    this.team,
  });

  final String id;
  final String employeeId;
  final String email;
  final String name;
  final String role;
  final bool isActive;
  final CurrentUserProfile profile;
  final int? numericId;
  final List<dynamic> managedTeams;
  final Map<String, dynamic> permissions;
  final String? teamId;
  final Map<String, dynamic>? team;
}

class CurrentUserProfile {
  const CurrentUserProfile({
    this.phone,
    this.company,
    this.branch,
    this.team,
    this.isDeviceBound = false,
  });

  final String? phone;
  final Company? company;
  final Branch? branch;
  final TeamInfo? team;
  final bool isDeviceBound;
}

class Company {
  const Company({required this.id, required this.name, this.code});

  final int id;
  final String name;
  final String? code;
}

class Branch {
  const Branch({required this.id, required this.name});

  final int id;
  final String name;
}

class TeamInfo {
  const TeamInfo({required this.id, required this.name});

  final int id;
  final String name;
}
