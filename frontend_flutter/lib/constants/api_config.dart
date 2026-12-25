class ApiConfig {
  // Physical Android Device (USB with `adb reverse tcp:8080 tcp:8080`): http://localhost:8080
  // Physical Android Device (LAN): --dart-define=API_BASE_URL=http://10.178.48.101:8080
  // Android Emulator: --dart-define=API_BASE_URL=http://10.0.2.2:8080
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  // Set your Google OAuth 2.0 Web Client ID (matching backend `google.client-id`)
  // so Android GoogleSignIn issues an ID token with the expected audience.
  static const String googleServerClientId = '';

  static const Duration requestTimeout = Duration(seconds: 30);

  static const String registerSendOtp = '/auth/register/send-otp';
  static const String registerVerifyOtp = '/auth/register/verify-otp';
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String googleAuth = '/auth/google';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String me = '/auth/me';

  static const String roleAssignmentQueue = '/approvals/role-assignment-queue';
  static String assignRole(int userId) => '/approvals/users/$userId/assign-role';

  static const String projects = '/projects';
  static String projectById(int id) => '/projects/$id';
  static String projectInventory(int id) => '/projects/$id/inventory';

  static const String inventory = '/inventory';
  static String inventoryDeduct(int id) => '/inventory/$id/deduct';
  static const String inventoryLogs = '/inventory/logs';
  static String inventoryProjects(int id) => '/inventory/$id/projects';

  static const String attendanceCheckIn = '/attendance/check-in';
  static const String attendanceCheckOut = '/attendance/check-out';
  static const String attendanceMy = '/attendance/my';
  static const String attendanceAll = '/attendance';

  static const String leaves = '/leaves';
  static const String leavesMy = '/leaves/my';
  static String leaveApprove(int id) => '/leaves/$id/approve';
  static String leaveReject(int id) => '/leaves/$id/reject';

  static const String reports = '/reports';
  static String reportDownload(int id) => '/reports/$id/download';
}
