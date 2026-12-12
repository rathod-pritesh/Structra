import 'package:material_ui/material_ui.dart';

class AppUser {
  final String name;
  final String email;
  final String role;
  final String company;
  final String initials;

  const AppUser({
    required this.name,
    required this.email,
    required this.role,
    this.company = 'Structra Construction',
    required this.initials,
  });
}

class ProjectItem {
  final String id;
  final String name;
  final String category;
  final String location;
  final int progress;
  final String status;
  final String deadline;

  const ProjectItem({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.progress,
    required this.status,
    required this.deadline,
  });
}

class InventoryItem {
  final String id;
  final String name;
  final String sku;
  final String category;
  double stock;
  final String unit;
  final double minBuffer;
  final String location;

  InventoryItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.stock,
    required this.unit,
    required this.minBuffer,
    required this.location,
  });
}

class DispatchLog {
  final String id;
  final String materialName;
  final double quantity;
  final String unit;
  final String project;
  final String purpose;
  final String timestamp;

  const DispatchLog({
    required this.id,
    required this.materialName,
    required this.quantity,
    required this.unit,
    required this.project,
    required this.purpose,
    required this.timestamp,
  });
}

class AttendanceRecord {
  final String id;
  final String employeeName;
  final String employeeEmail;
  final String date;
  final String checkInTime;
  String? checkOutTime;
  final String status;

  AttendanceRecord({
    required this.id,
    required this.employeeName,
    required this.employeeEmail,
    required this.date,
    required this.checkInTime,
    this.checkOutTime,
    this.status = 'Present',
  });
}

class LeaveRequest {
  final String id;
  final String employeeName;
  final String employeeEmail;
  final String leaveType;
  final String fromDate;
  final String toDate;
  final String reason;
  final String appliedAt;
  String status;
  String? reviewedBy;

  LeaveRequest({
    required this.id,
    required this.employeeName,
    required this.employeeEmail,
    required this.leaveType,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.appliedAt,
    this.status = 'Pending',
    this.reviewedBy,
  });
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
  final String id;
  final String name;
  final String email;
  String assignedRole;
  final String requestedAt;
  String status; // 'Pending Admin' | 'Pending Manager Login' | 'Active' | 'Declined'

  PendingUserRequest({
    required this.id,
    required this.name,
    required this.email,
    this.assignedRole = 'Employee',
    required this.requestedAt,
    this.status = 'Pending Admin',
  });
}

class AppState extends ChangeNotifier {
  AppUser currentUser = const AppUser(
    name: 'Site Employee',
    email: 'employee@structra.in',
    role: 'Employee',
    initials: 'SE',
  );

  final List<ProjectItem> projects = [];
  final List<InventoryItem> inventory = [];
  final List<DispatchLog> inventoryLog = [];
  final List<AttendanceRecord> attendanceRecords = [];
  final List<LeaveRequest> leaveRequests = [];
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

  void loginUser({
    required String name,
    required String email,
    required String role,
    required String initials,
  }) {
    currentUser = AppUser(
      name: name,
      email: email,
      role: role,
      initials: initials,
    );
    notifyListeners();
  }

  void addPendingSignup({
    required String name,
    required String email,
  }) {
    pendingUsers.insert(
      0,
      PendingUserRequest(
        id: 'USR-${DateTime.now().millisecondsSinceEpoch % 100000}',
        name: name,
        email: email,
        requestedAt: _timeNow(),
      ),
    );
    notifyListeners();
  }

  void adminReviewUser({
    required String userId,
    required String assignedRole,
    required bool approve,
  }) {
    for (final u in pendingUsers) {
      if (u.id == userId) {
        u.assignedRole = assignedRole;
        if (!approve) {
          u.status = 'Declined';
        } else if (assignedRole == 'Employee') {
          u.status = 'Pending Manager Login';
        } else {
          u.status = 'Active';
        }
        break;
      }
    }
    notifyListeners();
  }

  void managerReviewEmployeeLogin(String userId, bool approve) {
    for (final u in pendingUsers) {
      if (u.id == userId) {
        u.status = approve ? 'Active' : 'Declined';
        break;
      }
    }
    notifyListeners();
  }

  AttendanceRecord? get todayEmployeeAttendance {
    final today = _dateNow();
    for (final rec in attendanceRecords) {
      if (rec.employeeEmail == currentUser.email && rec.date == today) {
        return rec;
      }
    }
    return null;
  }

  void checkInEmployee() {
    if (todayEmployeeAttendance != null) return;
    attendanceRecords.insert(
      0,
      AttendanceRecord(
        id: 'ATT-${DateTime.now().millisecondsSinceEpoch % 100000}',
        employeeName: currentUser.name,
        employeeEmail: currentUser.email,
        date: _dateNow(),
        checkInTime: _timeNow(),
      ),
    );
    notifyListeners();
  }

  void checkOutEmployee() {
    final rec = todayEmployeeAttendance;
    if (rec == null || rec.checkOutTime != null) return;
    rec.checkOutTime = _timeNow();
    notifyListeners();
  }

  void applyLeave({
    required String leaveType,
    required String fromDate,
    required String toDate,
    required String reason,
  }) {
    leaveRequests.insert(
      0,
      LeaveRequest(
        id: 'LVE-${DateTime.now().millisecondsSinceEpoch % 100000}',
        employeeName: currentUser.name,
        employeeEmail: currentUser.email,
        leaveType: leaveType,
        fromDate: fromDate,
        toDate: toDate,
        reason: reason,
        appliedAt: _timeNow(),
      ),
    );
    notifyListeners();
  }

  void reviewLeave(String leaveId, bool approve) {
    for (final l in leaveRequests) {
      if (l.id == leaveId) {
        l.status = approve ? 'Approved' : 'Rejected';
        l.reviewedBy = currentUser.name;
        break;
      }
    }
    notifyListeners();
  }

  void createProject(ProjectItem project) {
    projects.insert(0, project);
    notifyListeners();
  }

  void addInventoryItem(InventoryItem item) {
    inventory.insert(0, item);
    notifyListeners();
  }

  void deductInventoryItem({
    required String materialId,
    required double quantity,
    required String project,
    required String purpose,
  }) {
    for (final item in inventory) {
      if (item.id == materialId) {
        item.stock = (item.stock - quantity).clamp(0, double.infinity);
        inventoryLog.insert(
          0,
          DispatchLog(
            id: 'LOG-${DateTime.now().millisecondsSinceEpoch % 100000}',
            materialName: item.name,
            quantity: quantity,
            unit: item.unit,
            project: project,
            purpose: purpose,
            timestamp: _timeNow(),
          ),
        );
        break;
      }
    }
    notifyListeners();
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
