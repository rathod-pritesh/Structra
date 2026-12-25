import 'dart:typed_data';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import '../constants/api_config.dart';
import '../services/api_client.dart';
import '../services/attendance_service.dart';
import '../services/auth_service.dart';
import '../services/inventory_service.dart';
import '../services/leave_service.dart';
import '../services/project_service.dart';
import '../services/report_service.dart';
import '../services/token_storage.dart';

class AppUser {
  final int id;
  final String name;
  final String email;
  final String role;
  final String company;
  final String initials;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.company = 'Structra Construction',
    required this.initials,
  });

  factory AppUser.fromDto(AuthUserDto dto) {
    final trimmed = dto.name.trim();
    final parts =
        trimmed.isEmpty ? <String>[] : trimmed.split(RegExp(r'\s+'));
    String initials = 'U';
    if (parts.length >= 2) {
      initials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (trimmed.length >= 2) {
      initials = trimmed.substring(0, 2).toUpperCase();
    } else if (trimmed.isNotEmpty) {
      initials = trimmed[0].toUpperCase();
    }

    return AppUser(
      id: dto.id,
      name: dto.name,
      email: dto.email,
      role: dto.role ?? 'EMPLOYEE',
      initials: initials,
    );
  }
}

class AdminOverview {
  final String id;
  final String title;
  final String date;
  final String submittedAt;
  final String managerName;
  final String summaryNote;
  final int projectsCount;
  String status;
  String? reviewedAt;

  AdminOverview({
    required this.id,
    required this.title,
    required this.date,
    required this.submittedAt,
    required this.managerName,
    required this.summaryNote,
    required this.projectsCount,
    this.status = 'Pending Review',
    this.reviewedAt,
  });
}

class PendingUserRequest {
  final int id;
  final String name;
  final String email;
  final String createdAt;
  String selectedRole;

  PendingUserRequest({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
    this.selectedRole = 'EMPLOYEE',
  });

  factory PendingUserRequest.fromDto(PendingRegistrationDto dto) {
    return PendingUserRequest(
      id: dto.id,
      name: dto.name,
      email: dto.email,
      createdAt: dto.createdAt,
    );
  }
}

class AppState extends ChangeNotifier {
  late final TokenStorage _tokenStorage;
  late final ApiClient _apiClient;
  late final AuthService authService;
  late final ProjectService projectService;
  late final InventoryService inventoryService;
  late final AttendanceService attendanceService;
  late final LeaveService leaveService;
  late final ReportService reportService;

  AppUser? _currentUser;
  String? _accessToken;
  bool isAuthenticated = false;
  bool isQueueLoading = false;

  bool isProjectsLoading = false;
  bool isCreatingProject = false;
  bool isUpdatingProject = false;
  bool isProjectInventoryLoading = false;
  String? projectsError;
  String? projectInventoryError;
  ProjectInventorySummaryDto? selectedProjectInventory;

  bool isInventoryLoading = false;
  bool isAddingInventory = false;
  bool isDeductingInventory = false;
  bool isInventoryLogsLoading = false;
  bool isMaterialUsageLoading = false;
  String? inventoryError;
  String? inventoryLogsError;
  String? materialUsageError;
  List<MaterialProjectUsageDto> selectedMaterialProjectUsage = [];

  bool isAttendanceLoading = false;
  bool isMarkingAttendance = false;
  String? attendanceError;
  String? _lastServerAttendanceDate;

  bool isLeavesLoading = false;
  bool isApplyingLeave = false;
  final Set<int> reviewingLeaveIds = {};
  String? leavesError;
  String? selectedLeaveStatusFilter;

  bool isReportsLoading = false;
  bool isUploadingReport = false;
  final Set<int> downloadingReportIds = {};
  String? reportsError;
  int? selectedReportProjectId;

  bool _isHandlingUnauthorized = false;
  bool sessionExpired = false;

  AppState({
    TokenStorage? tokenStorage,
    http.Client? httpClientOverride,
    AuthService? authServiceOverride,
    ProjectService? projectServiceOverride,
    InventoryService? inventoryServiceOverride,
    AttendanceService? attendanceServiceOverride,
    LeaveService? leaveServiceOverride,
    ReportService? reportServiceOverride,
  }) {
    _tokenStorage = tokenStorage ?? TokenStorage();
    _apiClient = ApiClient(
      client: httpClientOverride,
      tokenProvider: () async => _accessToken,
      onUnauthorized: handleSessionExpired,
    );
    authService = authServiceOverride ?? AuthService(_apiClient);
    projectService = projectServiceOverride ?? ProjectService(_apiClient);
    inventoryService =
        inventoryServiceOverride ?? InventoryService(_apiClient);
    attendanceService =
        attendanceServiceOverride ?? AttendanceService(_apiClient);
    leaveService = leaveServiceOverride ?? LeaveService(_apiClient);
    reportService = reportServiceOverride ?? ReportService(_apiClient);
  }

  AppUser get currentUser =>
      _currentUser ??
      const AppUser(
        id: 0,
        name: 'Guest',
        email: '',
        role: 'EMPLOYEE',
        initials: 'G',
      );

  final List<ProjectDto> projects = [];
  final List<InventoryItemDto> inventory = [];
  final List<InventoryLogDto> inventoryLog = [];
  final List<AttendanceRecordDto> attendanceRecords = [];
  final List<AttendanceRecordDto> allAttendanceRecords = [];
  final List<LeaveRequestDto> leaveRequests = [];
  final List<LeaveRequestDto> allLeaveRequests = [];
  final List<ProjectReportDto> reports = [];
  final List<AdminOverview> adminOverviews = [];
  final List<PendingUserRequest> pendingUsers = [];

  String _timeNow() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String _dateNow() {
    final now = DateTime.now();
    final dd = now.day.toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    return '$dd/$mm/${now.year}';
  }

  String _isoDateNow() {
    final now = DateTime.now();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '${now.year}-$mm-$dd';
  }

  Future<bool> restoreSession() async {
    final savedToken = await _tokenStorage.readToken();
    if (savedToken == null || savedToken.isEmpty) {
      _clearAuthState();
      return false;
    }

    _accessToken = savedToken;
    try {
      final userDto = await authService.getCurrentUser();
      if (userDto.role == null || userDto.role!.isEmpty) {
        await _tokenStorage.deleteToken();
        _clearAuthState();
        return false;
      }
      _currentUser = AppUser.fromDto(userDto);
      isAuthenticated = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _tokenStorage.deleteToken();
      }
      _clearAuthState();
      return false;
    } catch (_) {
      _clearAuthState();
      return false;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final session = await authService.login(
      email: email,
      password: password,
    );
    await _applySession(session);
  }

  Future<GoogleAuthOutcome> loginWithGoogle() async {
    final googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: ApiConfig.googleServerClientId.isEmpty
          ? null
          : ApiConfig.googleServerClientId,
    );

    final account = await googleSignIn.signIn();
    if (account == null) {
      throw const ApiException(message: 'Google Sign-In was cancelled.');
    }

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const ApiException(
        message:
            'Google ID token unavailable. Configure Google Web Client ID in ApiConfig.',
      );
    }

    final outcome = await authService.googleAuth(idToken);
    if (!outcome.created && outcome.session != null) {
      await _applySession(outcome.session!);
    }
    return outcome;
  }

  Future<void> _applySession(AuthSessionResponse session) async {
    final role = session.user.role;
    if (session.accessToken.isEmpty || role == null || role.isEmpty) {
      throw const ApiException(
        message: 'Account is not active or role is not assigned.',
      );
    }
    _accessToken = session.accessToken;
    await _tokenStorage.saveToken(session.accessToken);
    _currentUser = AppUser.fromDto(session.user);
    isAuthenticated = true;
    sessionExpired = false;
    notifyListeners();
  }

  Future<void> handleSessionExpired() async {
    if (_isHandlingUnauthorized) return;
    if (!isAuthenticated && (_accessToken == null || _accessToken!.isEmpty)) {
      return;
    }
    _isHandlingUnauthorized = true;
    try {
      await _tokenStorage.deleteToken();
      _clearAllSessionData();
      sessionExpired = true;
      notifyListeners();
    } finally {
      _isHandlingUnauthorized = false;
    }
  }

  void clearSessionExpiredFlag() {
    sessionExpired = false;
  }

  Future<void> logout() async {
    await _tokenStorage.deleteToken();
    try {
      final googleSignIn = GoogleSignIn();
      if (await googleSignIn.isSignedIn()) {
        await googleSignIn.signOut();
      }
    } catch (_) {}

    sessionExpired = false;
    _clearAllSessionData();
    notifyListeners();
  }

  void _clearAllSessionData() {
    _clearAuthState();
    projects.clear();
    selectedProjectInventory = null;
    projectsError = null;
    projectInventoryError = null;
    inventory.clear();
    inventoryLog.clear();
    selectedMaterialProjectUsage = [];
    inventoryError = null;
    inventoryLogsError = null;
    materialUsageError = null;
    attendanceRecords.clear();
    allAttendanceRecords.clear();
    attendanceError = null;
    _lastServerAttendanceDate = null;
    isAttendanceLoading = false;
    isMarkingAttendance = false;
    leaveRequests.clear();
    allLeaveRequests.clear();
    leavesError = null;
    selectedLeaveStatusFilter = null;
    isLeavesLoading = false;
    isApplyingLeave = false;
    reviewingLeaveIds.clear();
    reports.clear();
    reportsError = null;
    selectedReportProjectId = null;
    isReportsLoading = false;
    isUploadingReport = false;
    downloadingReportIds.clear();
    adminOverviews.clear();
    pendingUsers.clear();
  }

  void _clearAuthState() {
    _accessToken = null;
    _currentUser = null;
    isAuthenticated = false;
  }

  Future<void> fetchRoleAssignmentQueue() async {
    isQueueLoading = true;
    notifyListeners();
    try {
      final list = await authService.getRoleAssignmentQueue();
      pendingUsers
        ..clear()
        ..addAll(list.map(PendingUserRequest.fromDto));
    } finally {
      isQueueLoading = false;
      notifyListeners();
    }
  }

  Future<String> assignUserRole({
    required int userId,
    String? role,
    required bool approve,
  }) async {
    if (approve && role == 'ADMIN') {
      throw const ApiException(
        statusCode: 400,
        message: 'Cannot assign ADMIN role through approval queue.',
      );
    }
    try {
      final msg = await authService.assignRole(
        userId: userId,
        role: role,
        approve: approve,
      );
      await fetchRoleAssignmentQueue();
      return msg;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        try {
          await fetchRoleAssignmentQueue();
        } catch (_) {}
      }
      rethrow;
    }
  }

  AttendanceRecordDto? get todayEmployeeAttendance {
    final targetDate = _lastServerAttendanceDate ?? _isoDateNow();
    for (final rec in attendanceRecords) {
      if (rec.date == targetDate) {
        return rec;
      }
    }
    return null;
  }

  ApiException _mapAttendanceException(
    ApiException e, {
    required String fallback,
    String? conflictMessage,
    String? notFoundMessage,
  }) {
    if (e.statusCode == 401) return e;
    if (e.statusCode == 403) {
      return const ApiException(
        statusCode: 403,
        message: 'You do not have permission to access attendance.',
      );
    }
    if (e.statusCode == 404 && notFoundMessage != null) {
      return ApiException(statusCode: 404, message: notFoundMessage);
    }
    if (e.statusCode == 409 && conflictMessage != null) {
      return ApiException(statusCode: 409, message: conflictMessage);
    }
    if (e.statusCode == 400) {
      return ApiException(
        statusCode: 400,
        message: e.message.isNotEmpty ? e.message : 'Invalid attendance request.',
      );
    }
    return ApiException(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message.isNotEmpty ? e.message : fallback,
    );
  }

  Future<void> fetchMyAttendance() async {
    isAttendanceLoading = true;
    attendanceError = null;
    notifyListeners();
    try {
      final fetched = await attendanceService.getMyAttendance();
      attendanceRecords
        ..clear()
        ..addAll(fetched);
    } on ApiException catch (e) {
      final mapped = _mapAttendanceException(
        e,
        fallback: 'Failed to load attendance history.',
      );
      attendanceError = mapped.message;
      throw mapped;
    } catch (_) {
      attendanceError = 'Failed to load attendance history. Please try again.';
      rethrow;
    } finally {
      isAttendanceLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllAttendance() async {
    isAttendanceLoading = true;
    attendanceError = null;
    notifyListeners();
    try {
      final fetched = await attendanceService.getAllAttendance();
      allAttendanceRecords
        ..clear()
        ..addAll(fetched);
    } on ApiException catch (e) {
      final mapped = _mapAttendanceException(
        e,
        fallback: 'Failed to load employee attendance.',
      );
      attendanceError = mapped.message;
      throw mapped;
    } catch (_) {
      attendanceError = 'Failed to load employee attendance. Please try again.';
      rethrow;
    } finally {
      isAttendanceLoading = false;
      notifyListeners();
    }
  }

  Future<AttendanceRecordDto> checkIn() async {
    if (isMarkingAttendance) {
      throw const ApiException(message: 'Attendance action already in progress.');
    }
    isMarkingAttendance = true;
    notifyListeners();
    try {
      final created = await attendanceService.checkIn();
      _lastServerAttendanceDate = created.date;
      attendanceRecords.removeWhere(
        (r) => r.id == created.id || r.date == created.date,
      );
      attendanceRecords.insert(0, created);
      attendanceError = null;
      return created;
    } on ApiException catch (e) {
      final mapped = _mapAttendanceException(
        e,
        fallback: 'Failed to check in.',
        conflictMessage: 'You have already checked in for today.',
      );
      if (e.statusCode == 409) {
        try {
          await fetchMyAttendance();
        } catch (_) {}
      }
      throw mapped;
    } finally {
      isMarkingAttendance = false;
      notifyListeners();
    }
  }

  Future<AttendanceRecordDto> checkOut() async {
    if (isMarkingAttendance) {
      throw const ApiException(message: 'Attendance action already in progress.');
    }
    isMarkingAttendance = true;
    notifyListeners();
    try {
      final updated = await attendanceService.checkOut();
      _lastServerAttendanceDate = updated.date;
      final idx = attendanceRecords.indexWhere(
        (r) => r.id == updated.id || r.date == updated.date,
      );
      if (idx != -1) {
        attendanceRecords[idx] = updated;
      } else {
        attendanceRecords.insert(0, updated);
      }
      attendanceError = null;
      return updated;
    } on ApiException catch (e) {
      final mapped = _mapAttendanceException(
        e,
        fallback: 'Failed to check out.',
        notFoundMessage:
            'No check-in record found for today. Please check in first.',
        conflictMessage: 'You have already checked out for today.',
      );
      if (e.statusCode == 404 || e.statusCode == 409) {
        try {
          await fetchMyAttendance();
        } catch (_) {}
      }
      throw mapped;
    } finally {
      isMarkingAttendance = false;
      notifyListeners();
    }
  }

  ApiException _mapLeaveException(
    ApiException e, {
    required String fallback,
    String? notFoundMessage,
    String? conflictMessage,
  }) {
    if (e.statusCode == 401) return e;
    if (e.statusCode == 403) {
      return const ApiException(
        statusCode: 403,
        message: 'You do not have permission to perform this leave action.',
      );
    }
    if (e.statusCode == 404 && notFoundMessage != null) {
      return ApiException(statusCode: 404, message: notFoundMessage);
    }
    if (e.statusCode == 409 && conflictMessage != null) {
      return ApiException(statusCode: 409, message: conflictMessage);
    }
    if (e.statusCode == 400) {
      return ApiException(
        statusCode: 400,
        message: e.message.isNotEmpty ? e.message : 'Invalid leave request.',
      );
    }
    return ApiException(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message.isNotEmpty ? e.message : fallback,
    );
  }

  Future<void> fetchMyLeaves() async {
    isLeavesLoading = true;
    leavesError = null;
    notifyListeners();
    try {
      final fetched = await leaveService.getMyLeaves();
      leaveRequests
        ..clear()
        ..addAll(fetched);
    } on ApiException catch (e) {
      final mapped = _mapLeaveException(
        e,
        fallback: 'Failed to load your leave requests.',
      );
      leavesError = mapped.message;
      throw mapped;
    } catch (_) {
      leavesError = 'Failed to load your leave requests. Please try again.';
      rethrow;
    } finally {
      isLeavesLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllLeaves({String? status}) async {
    isLeavesLoading = true;
    leavesError = null;
    selectedLeaveStatusFilter = status;
    notifyListeners();
    try {
      final fetched = await leaveService.getAllLeaves(status: status);
      allLeaveRequests
        ..clear()
        ..addAll(fetched);
    } on ApiException catch (e) {
      final mapped = _mapLeaveException(
        e,
        fallback: 'Failed to load leave requests.',
      );
      leavesError = mapped.message;
      throw mapped;
    } catch (_) {
      leavesError = 'Failed to load leave requests. Please try again.';
      rethrow;
    } finally {
      isLeavesLoading = false;
      notifyListeners();
    }
  }

  Future<LeaveRequestDto> applyLeave({
    required String leaveType,
    required DateTime fromDate,
    required DateTime toDate,
    required String reason,
  }) async {
    if (isApplyingLeave) {
      throw const ApiException(
        message: 'Leave application is already being submitted.',
      );
    }
    isApplyingLeave = true;
    notifyListeners();
    try {
      final created = await leaveService.applyLeave(
        leaveType: leaveType,
        fromDate: fromDate,
        toDate: toDate,
        reason: reason,
      );
      leaveRequests.removeWhere((l) => l.id == created.id);
      leaveRequests.insert(0, created);
      leavesError = null;
      return created;
    } on ApiException catch (e) {
      throw _mapLeaveException(
        e,
        fallback: 'Failed to submit leave request.',
      );
    } finally {
      isApplyingLeave = false;
      notifyListeners();
    }
  }

  Future<LeaveRequestDto> reviewLeave(int leaveId, bool approve) async {
    if (reviewingLeaveIds.contains(leaveId)) {
      throw const ApiException(
        message: 'Leave review is already in progress.',
      );
    }
    reviewingLeaveIds.add(leaveId);
    notifyListeners();
    try {
      final updated = approve
          ? await leaveService.approveLeave(leaveId)
          : await leaveService.rejectLeave(leaveId);
      final idx = allLeaveRequests.indexWhere((l) => l.id == updated.id);
      if (selectedLeaveStatusFilter != null &&
          selectedLeaveStatusFilter != updated.status) {
        if (idx != -1) {
          allLeaveRequests.removeAt(idx);
        }
      } else if (idx != -1) {
        allLeaveRequests[idx] = updated;
      } else {
        allLeaveRequests.insert(0, updated);
      }
      return updated;
    } on ApiException catch (e) {
      throw _mapLeaveException(
        e,
        fallback: 'Failed to update leave request.',
        notFoundMessage: 'Leave request no longer exists.',
        conflictMessage: 'This leave request has already been reviewed.',
      );
    } finally {
      reviewingLeaveIds.remove(leaveId);
      notifyListeners();
    }
  }

  Future<void> fetchProjects() async {
    isProjectsLoading = true;
    projectsError = null;
    notifyListeners();
    try {
      final fetched = await projectService.getProjects();
      projects
        ..clear()
        ..addAll(fetched);
    } on ApiException catch (e) {
      projectsError = e.message;
      rethrow;
    } catch (_) {
      projectsError = 'Failed to load projects. Please try again.';
      rethrow;
    } finally {
      isProjectsLoading = false;
      notifyListeners();
    }
  }

  Future<ProjectDto> createProject({
    required String name,
    required String location,
    String? deadline,
  }) async {
    if (isCreatingProject) {
      throw const ApiException(message: 'Project creation is already in progress.');
    }
    final cleanName = name.trim();
    final cleanLocation = location.trim();
    if (cleanName.isEmpty || cleanLocation.isEmpty) {
      throw const ApiException(
        message: 'Project name and location are required.',
      );
    }

    isCreatingProject = true;
    notifyListeners();
    try {
      final created = await projectService.createProject(
        name: cleanName,
        location: cleanLocation,
        deadline: deadline,
      );
      projects.removeWhere((p) => p.id == created.id);
      projects.insert(0, created);
      return created;
    } finally {
      isCreatingProject = false;
      notifyListeners();
    }
  }

  Future<ProjectDto> updateProject({
    required int id,
    int? progress,
    String? status,
    String? deadline,
    String? location,
  }) async {
    if (isUpdatingProject) {
      throw const ApiException(message: 'Project update is already in progress.');
    }

    isUpdatingProject = true;
    notifyListeners();
    try {
      final updated = await projectService.updateProject(
        id: id,
        progress: progress,
        status: status,
        deadline: deadline,
        location: location,
      );
      final idx = projects.indexWhere((p) => p.id == updated.id);
      if (idx != -1) {
        projects[idx] = updated;
      } else {
        projects.insert(0, updated);
      }
      return updated;
    } finally {
      isUpdatingProject = false;
      notifyListeners();
    }
  }

  Future<void> fetchProjectInventory(int projectId) async {
    isProjectInventoryLoading = true;
    projectInventoryError = null;
    selectedProjectInventory = null;
    notifyListeners();
    try {
      selectedProjectInventory =
          await projectService.getProjectInventory(projectId);
    } on ApiException catch (e) {
      projectInventoryError = e.message;
    } catch (_) {
      projectInventoryError = 'Failed to load project material usage.';
    } finally {
      isProjectInventoryLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchInventory() async {
    isInventoryLoading = true;
    inventoryError = null;
    notifyListeners();
    try {
      final fetched = await inventoryService.getInventory();
      inventory
        ..clear()
        ..addAll(fetched);
    } on ApiException catch (e) {
      inventoryError = e.message;
      rethrow;
    } catch (_) {
      inventoryError = 'Failed to load inventory. Please try again.';
      rethrow;
    } finally {
      isInventoryLoading = false;
      notifyListeners();
    }
  }

  Future<InventoryItemDto> addInventoryItem({
    required String name,
    required String sku,
    required String category,
    required double stock,
    required String unit,
    double? minBuffer,
    required String location,
  }) async {
    if (isAddingInventory) {
      throw const ApiException(
        message: 'Material creation is already in progress.',
      );
    }
    isAddingInventory = true;
    notifyListeners();
    try {
      final created = await inventoryService.createItem(
        name: name,
        sku: sku,
        category: category,
        stock: stock,
        unit: unit,
        minBuffer: minBuffer,
        location: location,
      );
      inventory.removeWhere((item) => item.id == created.id);
      inventory.insert(0, created);
      return created;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        throw const ApiException(
          statusCode: 409,
          code: 'DUPLICATE_SKU',
          message: 'SKU already exists. Please use a different SKU.',
        );
      }
      rethrow;
    } finally {
      isAddingInventory = false;
      notifyListeners();
    }
  }

  Future<DeductInventoryResponseDto> deductInventoryItem({
    required int materialId,
    required double quantity,
    required int projectId,
    required String purpose,
  }) async {
    if (isDeductingInventory) {
      throw const ApiException(
        message: 'Usage logging is already in progress.',
      );
    }
    isDeductingInventory = true;
    notifyListeners();
    try {
      final res = await inventoryService.deductStock(
        id: materialId,
        quantity: quantity,
        projectId: projectId,
        purpose: purpose,
      );
      final idx = inventory.indexWhere((item) => item.id == res.item.id);
      if (idx != -1) {
        inventory[idx] = res.item;
      } else {
        inventory.insert(0, res.item);
      }
      inventoryLog.removeWhere((log) => log.id == res.log.id);
      inventoryLog.insert(0, res.log);
      return res;
    } finally {
      isDeductingInventory = false;
      notifyListeners();
    }
  }

  Future<void> fetchInventoryLogs({
    int? projectId,
    int? materialId,
  }) async {
    isInventoryLogsLoading = true;
    inventoryLogsError = null;
    notifyListeners();
    try {
      final logs = await inventoryService.getLogs(
        projectId: projectId,
        materialId: materialId,
      );
      inventoryLog
        ..clear()
        ..addAll(logs);
    } on ApiException catch (e) {
      inventoryLogsError = e.message;
      rethrow;
    } catch (_) {
      inventoryLogsError = 'Failed to load usage logs. Please try again.';
      rethrow;
    } finally {
      isInventoryLogsLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchMaterialProjectUsage(int materialId) async {
    isMaterialUsageLoading = true;
    materialUsageError = null;
    selectedMaterialProjectUsage = [];
    notifyListeners();
    try {
      selectedMaterialProjectUsage =
          await inventoryService.getMaterialProjectUsage(materialId);
    } on ApiException catch (e) {
      materialUsageError = e.message;
    } catch (_) {
      materialUsageError = 'Failed to load material project usage.';
    } finally {
      isMaterialUsageLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchReports({int? projectId}) async {
    isReportsLoading = true;
    reportsError = null;
    selectedReportProjectId = projectId;
    notifyListeners();
    try {
      final fetched = await reportService.getReports(projectId: projectId);
      reports
        ..clear()
        ..addAll(fetched);
    } on ApiException catch (e) {
      reportsError = e.message;
      rethrow;
    } catch (_) {
      reportsError = 'Failed to load reports. Please try again.';
      rethrow;
    } finally {
      isReportsLoading = false;
      notifyListeners();
    }
  }

  Future<ProjectReportDto> uploadReport({
    required String title,
    int? projectId,
    required String fileName,
    Uint8List? fileBytes,
    String? filePath,
  }) async {
    if (isUploadingReport) {
      throw const ApiException(message: 'Report upload is already in progress.');
    }
    isUploadingReport = true;
    notifyListeners();
    try {
      final created = await reportService.uploadReport(
        title: title,
        projectId: projectId,
        fileName: fileName,
        fileBytes: fileBytes,
        filePath: filePath,
      );
      if (selectedReportProjectId == null ||
          selectedReportProjectId == created.projectId) {
        reports.removeWhere((r) => r.id == created.id);
        reports.insert(0, created);
      }
      reportsError = null;
      return created;
    } finally {
      isUploadingReport = false;
      notifyListeners();
    }
  }

  Future<Uint8List> downloadReportBytes(int reportId) async {
    if (downloadingReportIds.contains(reportId)) {
      throw const ApiException(message: 'Download already in progress.');
    }
    downloadingReportIds.add(reportId);
    notifyListeners();
    try {
      return await reportService.downloadReportBytes(reportId);
    } finally {
      downloadingReportIds.remove(reportId);
      notifyListeners();
    }
  }

  void sendOverviewToAdmin({
    required String title,
    required String summaryNote,
  }) {
    adminOverviews.insert(
      0,
      AdminOverview(
        id: 'OVR-${DateTime.now().millisecondsSinceEpoch % 100000}',
        title: title,
        date: _dateNow(),
        submittedAt: _timeNow(),
        managerName: currentUser.name,
        summaryNote: summaryNote,
        projectsCount: projects.length,
      ),
    );
    notifyListeners();
  }

  void approveAdminOverview(String overviewId) {
    for (final o in adminOverviews) {
      if (o.id == overviewId) {
        o.status = 'Reviewed';
        o.reviewedAt = _timeNow();
        break;
      }
    }
    notifyListeners();
  }
}
