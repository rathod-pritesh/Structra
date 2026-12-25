import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../services/api_client.dart';
import '../services/leave_service.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAttendance();
      _loadLeaves();
    });
  }

  Future<void> _loadLeaves() async {
    try {
      await widget.appState.fetchMyLeaves();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Failed to load leave requests.',
        type: ToastType.error,
      );
    }
  }

  Future<void> _loadAttendance() async {
    try {
      await widget.appState.fetchMyAttendance();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Failed to load attendance.',
        type: ToastType.error,
      );
    }
  }

  Future<void> _handleCheckIn() async {
    try {
      await widget.appState.checkIn();
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Checked in for today!',
        type: ToastType.success,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Check-in failed. Please try again.',
        type: ToastType.error,
      );
    }
  }

  Future<void> _handleCheckOut() async {
    try {
      await widget.appState.checkOut();
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Checked out for today!',
        type: ToastType.info,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Check-out failed. Please try again.',
        type: ToastType.error,
      );
    }
  }

  void _openApplyLeaveModal() {
    String leaveType = 'Casual Leave';
    DateTime? fromDate;
    DateTime? toDate;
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
          builder: (ctx, setModalState) => AnimatedBuilder(
            animation: widget.appState,
            builder: (_, _) {
              final submitting = widget.appState.isApplyingLeave;
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);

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
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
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
                        'Leave Type *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children:
                            ['Casual Leave', 'Sick Leave', 'Emergency'].map((t) {
                          final active = leaveType == t;
                          return ChoiceChip(
                            label: Text(t),
                            selected: active,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color:
                                  active ? Colors.white : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            onSelected: submitting
                                ? null
                                : (_) => setModalState(() => leaveType = t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'From Date *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: submitting
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: fromDate ?? today,
                                  firstDate: today,
                                  lastDate: DateTime(now.year + 2),
                                );
                                if (picked != null) {
                                  setModalState(() {
                                    fromDate = picked;
                                    if (toDate != null &&
                                        toDate!.isBefore(picked)) {
                                      toDate = picked;
                                    }
                                    errorMsg = null;
                                  });
                                }
                              },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.inputBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                fromDate != null
                                    ? formatReadableDate(fromDate!)
                                    : 'Select start date',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: fromDate != null
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'To Date *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: submitting
                            ? null
                            : () async {
                                final minDate = fromDate ?? today;
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: toDate != null &&
                                          !toDate!.isBefore(minDate)
                                      ? toDate!
                                      : minDate,
                                  firstDate: minDate,
                                  lastDate: DateTime(now.year + 2),
                                );
                                if (picked != null) {
                                  setModalState(() {
                                    toDate = picked;
                                    errorMsg = null;
                                  });
                                }
                              },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.inputBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                toDate != null
                                    ? formatReadableDate(toDate!)
                                    : 'Select end date',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: toDate != null
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AuthInput(
                        label: 'Reason *',
                        placeholder: 'Briefly explain your reason',
                        controller: reasonCtrl,
                        maxLines: 2,
                      ),
                      PrimaryButton(
                        title: 'Submit Leave Request →',
                        loading: submitting,
                        onPressed: submitting
                            ? null
                            : () async {
                                final reason = reasonCtrl.text.trim();
                                if (fromDate == null || toDate == null) {
                                  setModalState(() => errorMsg =
                                      'Please select both start and end dates.');
                                  return;
                                }
                                if (toDate!.isBefore(fromDate!)) {
                                  setModalState(() => errorMsg =
                                      'End date cannot be earlier than start date.');
                                  return;
                                }
                                if (reason.isEmpty) {
                                  setModalState(() =>
                                      errorMsg = 'Please enter a reason.');
                                  return;
                                }

                                setModalState(() => errorMsg = null);
                                try {
                                  await widget.appState.applyLeave(
                                    leaveType: leaveType,
                                    fromDate: fromDate!,
                                    toDate: toDate!,
                                    reason: reason,
                                  );
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  if (!mounted) return;
                                  showAppToast(
                                    context,
                                    message:
                                        'Leave request sent to Site Manager.',
                                    type: ToastType.success,
                                  );
                                  widget.appState
                                      .fetchMyLeaves()
                                      .catchError((_) {});
                                } on ApiException catch (e) {
                                  if (ctx.mounted) {
                                    setModalState(() => errorMsg = e.message);
                                  }
                                } catch (_) {
                                  if (ctx.mounted) {
                                    setModalState(() => errorMsg =
                                        'Failed to submit leave request.');
                                  }
                                }
                              },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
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
    final myRecords = state.attendanceRecords;
    final isCheckedIn = todayRec != null;
    final isCheckedOut = todayRec?.isCheckedOut ?? false;
    final marking = state.isMarkingAttendance;

    return RefreshIndicator(
      onRefresh: _loadAttendance,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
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
                  if (state.isAttendanceLoading && myRecords.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.attendanceError != null && myRecords.isEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.attendanceError!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _loadAttendance,
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  else ...[
                    if (todayRec != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date: ${todayRec.date}  •  Status: ${todayRec.status}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Check-In: ${todayRec.checkInTime}${todayRec.isCheckedOut ? '  •  Check-Out: ${todayRec.checkOutTime}' : ''}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (todayRec.localDurationText != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                'Duration: ${todayRec.localDurationText}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: Text(
                          'Tap below when you arrive on site to mark your attendance.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ),
                    PrimaryButton(
                      title: !isCheckedIn
                          ? 'Mark Check-In ✓'
                          : !isCheckedOut
                              ? 'Mark Check-Out →'
                              : 'Attendance Completed Today ✓',
                      loading: marking,
                      color: !isCheckedIn
                          ? AppColors.success
                          : AppColors.primary,
                      onPressed: marking
                          ? null
                          : !isCheckedIn
                              ? _handleCheckIn
                              : !isCheckedOut
                                  ? _handleCheckOut
                                  : null,
                    ),
                  ],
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
            if (state.isAttendanceLoading && myRecords.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.attendanceError != null && myRecords.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    Text(
                      state.attendanceError!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _loadAttendance,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (myRecords.isEmpty)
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
                      Expanded(
                        child: Column(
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
                            const SizedBox(height: 2),
                            Text(
                              rec.isCheckedOut
                                  ? 'In: ${rec.checkInTime} • Out: ${rec.checkOutTime}'
                                  : 'In: ${rec.checkInTime} • Pending check-out',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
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
      ),
    );
  }

  Widget _buildLeaveTab(AppState state, AppUser user) {
    final myLeaves = state.leaveRequests;

    return RefreshIndicator(
      onRefresh: _loadLeaves,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                  label: const Text('Apply',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (state.isLeavesLoading && myLeaves.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.leavesError != null && myLeaves.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    Text(
                      state.leavesError!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _loadLeaves,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (myLeaves.isEmpty)
              const EmptyStateCard(
                icon: Icons.event_busy_rounded,
                title: 'No Leave Applications Yet',
                subtitle:
                    "Tap '+ Apply' above to submit a leave request to your Site Manager.",
              )
            else
              ...myLeaves.map((leave) {
                final isApproved = leave.isApproved;
                final isRejected = leave.isRejected;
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
                        '${formatReadableDate(leave.fromDate)} → ${formatReadableDate(leave.toDate)}',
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
                      const SizedBox(height: 4),
                      Text(
                        'Applied ${formatReadableDate(leave.appliedAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
