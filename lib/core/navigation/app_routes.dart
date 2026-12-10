/// Route path and name definitions used across the app.
abstract class AppRoutes {
  static const String initialRoute = '/splash';
  static const String splash = '/splash';
  static const String sessionCheck = '/session-check';
  static const String login = '/login';
  static const String home = '/home';
  static const String homeName = 'home';
  static const String requests = '/requests';
  static const String requestsName = 'requests';
  static const String tasks = '/tasks';
  static const String tasksName = 'tasks';
  static const String taskDetails = '/tasks/:taskId';
  static const String taskDetailsName = 'taskDetails';
  static const String profileName = 'profile';
  static const String attendanceDetailsName = 'attendanceDetails';
  static const String attendanceDetails = '/attendance-details';
  static const String absences = '/attendance/absences';
  static const String absencesName = 'attendanceAbsences';
  static const String attendanceOverview = '/attendance/overview';
  static const String attendanceOverviewName = 'attendanceOverview';
  static const String earlyCheckoutRequests =
      '/attendance/early-checkout-requests';
  static const String earlyCheckoutRequestsName = 'earlyCheckoutRequests';
  static const String legacyWebsiteCheckIn = '/legacy-website-checkin';
  static const String legacyWebsiteCheckInName = 'legacyWebsiteCheckIn';
  static const String profile = '/profile';
  static const String personalInformation = '/profile/personal-information';
  static const String employmentDetails = '/profile/employment-details';
  static const String settings = '/profile/settings';
  static const String privacyPolicy = '/profile/privacy-policy';
  static const String termsAndConditions = '/profile/terms-and-conditions';
  static const String notifications = '/notifications';
}
