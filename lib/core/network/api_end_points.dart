class ApisEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://hub.serv5group.com/api/v1/',
  );
  static const String login = 'auth/login';
  static const String refresh = 'auth/refresh';
  static const String me = 'auth/me';
  static const String logout = 'auth/logout';
  static const String checkIn = 'attendance/check-in';
  static const String checkOut = 'attendance/check-out';
  static const String attendanceToday = 'attendance/today';
  static const String attendanceHistory = 'attendance/history';
  static const String earlyCheckoutRequest =
      'attendance/early-checkout-request';
  static const String earlyCheckoutRequests =
      'attendance/early-checkout-requests';
  static String earlyCheckoutDecision(String attendanceId) =>
      'attendance/$attendanceId/early-checkout-decision';
  static const String leaveBalances = 'leaves/balances';
  static const String leaves = 'leaves';
  static const String tasks = 'tasks';
  static String taskDetails(String taskId) => 'tasks/$taskId';
  static String taskStatus(String taskId) => 'tasks/$taskId/status';
  static String reassignAbsentTasks(String employeeId) =>
      'tasks/reassign-absent/$employeeId';
  static const String attendanceAbsences = 'attendance/absences';
  static const String attendanceOverview = 'attendance/overview';
  static const String attendanceSummary = 'reports/my-attendance-summary';
}

abstract class AuthApiKey {
  static const String data = 'data';
  static const String error = 'error';
  static const String code = 'code';
  static const String user = 'user';
  static const String token = 'token';
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String expiresInSeconds = 'expires_in_seconds';
  static const String refreshExpiresInSeconds = 'refresh_expires_in_seconds';
  static const String expiresAt = 'expires_at';
  static const String refreshExpiresAt = 'refresh_expires_at';
}
