import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../state/app_state.dart';
import '../widgets/structra_widgets.dart';
import 'profile_view.dart';

class EmployeeShell extends StatefulWidget {
  final AppState appState;
  final VoidCallback onLogOut;

  const EmployeeShell({
    super.key,
    required this.appState,
    required this.onLogOut,
  });

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _tabIndex = 0;

  void _openApplyLeaveModal() {
    String leaveType = 'Casual Leave';
    final fromCtrl = TextEditingController();
    final toCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Apply for Leave',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Request will be sent to your Site Manager for approval',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    if (errorMsg != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          errorMsg!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const Text(
                      'Leave Type',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['Casual Leave', 'Sick Leave', 'Emergency'].map((t) {
                        final active = leaveType == t;
                        return ChoiceChip(
                          label: Text(t),
                          selected: active,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: active ? Colors.white : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setModalState(() => leaveType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    AuthInput(
                      label: 'From Date *',
                      placeholder: 'e.g. 12/12/2026',
                      controller: fromCtrl,
                    ),
                    AuthInput(
                      label: 'To Date *',
                      placeholder: 'e.g. 13/12/2026',
                      controller: toCtrl,
                    ),
                    AuthInput(
                      label: 'Reason *',
                      placeholder: 'Briefly explain your reason',
                      controller: reasonCtrl,
                      maxLines: 2,
                    ),
                    PrimaryButton(
                      title: 'Submit Leave Request →',
                      onPressed: () {
                        if (fromCtrl.text.trim().isEmpty ||
                            toCtrl.text.trim().isEmpty ||
                            reasonCtrl.text.trim().isEmpty) {
                          setModalState(() =>
                              errorMsg = 'Please fill in dates and reason.');
                          return;
                        }
                        widget.appState.applyLeave(
                          leaveType: leaveType,
                          fromDate: fromCtrl.text.trim(),
                          toDate: toCtrl.text.trim(),
                          reason: reasonCtrl.text.trim(),
                        );
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final user = state.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StructraTopBar(),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildAttendanceTab(state, user),
          _buildLeaveTab(state, user),
          ProfileView(user: user, onLogOut: widget.onLogOut),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.navyLight,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fingerprint_rounded),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_rounded),
            label: 'Leave',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceTab(AppState state, AppUser user) {
    final todayRec = state.todayEmployeeAttendance;
    final myRecords = state.attendanceRecords
        .where((r) => r.employeeEmail == user.email)
        .toList();
    final isCheckedIn = todayRec != null;
    final isCheckedOut = todayRec?.checkOutTime != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EMPLOYEE PORTAL',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Daily Attendance & Leave',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Today's Attendance",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isCheckedOut
                            ? AppColors.navyLight
                            : isCheckedIn
                                ? AppColors.successLight
                                : AppColors.amberLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isCheckedOut
                            ? 'Checked Out'
                            : isCheckedIn
                                ? 'Checked In ✓'
                                : 'Not Marked',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isCheckedOut
                              ? AppColors.primary
                              : isCheckedIn
                                  ? AppColors.success
                                  : AppColors.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (todayRec != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      'Check-In: ${todayRec.checkInTime}${todayRec.checkOutTime != null ? '  •  Check-Out: ${todayRec.checkOutTime}' : ''}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: Text(
                      'Tap below when you arrive on site to mark your attendance.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                PrimaryButton(
                  title: !isCheckedIn
                      ? 'Mark Check-In ✓'
                      : !isCheckedOut
                          ? 'Mark Check-Out →'
                          : 'Attendance Completed Today ✓',
                  color: !isCheckedIn ? AppColors.success : AppColors.primary,
                  onPressed: !isCheckedIn
                      ? state.checkInEmployee
                      : !isCheckedOut
                          ? state.checkOutEmployee
                          : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Attendance History',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (myRecords.isEmpty)
            const EmptyStateCard(
              icon: Icons.access_time_rounded,
              title: 'No Attendance Records Yet',
              subtitle: 'Your daily check-ins will appear here.',
            )
          else
            ...myRecords.map((rec) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rec.date,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'In: ${rec.checkInTime}${rec.checkOutTime != null ? ' • Out: ${rec.checkOutTime}' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        rec.status,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLeaveTab(AppState state, AppUser user) {
    final myLeaves = state.leaveRequests
        .where((l) => l.employeeEmail == user.email)
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Leave Requests',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Apply & track Site Manager approval',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _openApplyLeaveModal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Apply', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (myLeaves.isEmpty)
            const EmptyStateCard(
              icon: Icons.event_busy_rounded,
              title: 'No Leave Applications Yet',
              subtitle: "Tap '+ Apply' above to submit a leave request to your Site Manager.",
            )
          else
            ...myLeaves.map((leave) {
              final isApproved = leave.status == 'Approved';
              final isRejected = leave.status == 'Rejected';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          leave.leaveType,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isApproved
                                ? AppColors.successLight
                                : isRejected
                                    ? AppColors.errorLight
                                    : AppColors.amberLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            leave.status,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isApproved
                                  ? AppColors.success
                                  : isRejected
                                      ? AppColors.error
                                      : AppColors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${leave.fromDate} → ${leave.toDate}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      leave.reason,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
