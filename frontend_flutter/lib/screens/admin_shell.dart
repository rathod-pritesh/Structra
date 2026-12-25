import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../constants/roles.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../widgets/inventory_widgets.dart';
import '../widgets/project_widgets.dart';
import '../widgets/report_widgets.dart';
import '../widgets/structra_widgets.dart';
import 'profile_view.dart';

class AdminShell extends StatefulWidget {
  final AppState appState;
  final VoidCallback onLogOut;

  const AdminShell({
    super.key,
    required this.appState,
    required this.onLogOut,
  });

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tabIndex = 0;
  final Set<int> _processingUserIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProjects();
      _loadInventory();
      _loadAttendance();
      _loadReports();
      _loadQueue();
    });
  }

  Future<void> _loadReports() async {
    try {
      await widget.appState
          .fetchReports(projectId: widget.appState.selectedReportProjectId);
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {}
  }

  Future<void> _refreshOverviewsTab() async {
    await Future.wait([
      _loadAttendance(),
      _loadReports(),
    ]);
  }

  Future<void> _loadAttendance() async {
    try {
      await widget.appState.fetchAllAttendance();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {}
  }

  Future<void> _loadProjects() async {
    try {
      await widget.appState.fetchProjects();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {}
  }

  Future<void> _loadInventory() async {
    try {
      await Future.wait([
        widget.appState.fetchInventory(),
        widget.appState.fetchInventoryLogs(),
      ]);
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {}
  }

  Future<void> _refreshInventory() async {
    if (widget.appState.projects.isEmpty) {
      await _loadProjects();
    }
    await _loadInventory();
  }

  Future<void> _loadQueue() async {
    try {
      await widget.appState.fetchRoleAssignmentQueue();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {}
  }

  Future<void> _handleDecision(PendingUserRequest user, bool approve) async {
    if (_processingUserIds.contains(user.id)) return;
    setState(() => _processingUserIds.add(user.id));

    try {
      final msg = await widget.appState.assignUserRole(
        userId: user.id,
        role: approve ? user.selectedRole : null,
        approve: approve,
      );
      if (!mounted) return;
      showAppToast(
        context,
        message: msg,
        type: approve ? ToastType.success : ToastType.warning,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Action failed. Please try again.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _processingUserIds.remove(user.id));
    }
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
          _buildHome(state, user),
          _buildProjectsReadOnly(state),
          _buildInventoryReadOnly(state),
          _buildOverviews(state),
          _buildRoleApprovals(state),
          ProfileView(user: user, onLogOut: widget.onLogOut),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.navyLight,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          if (i == 1 && state.projects.isEmpty && !state.isProjectsLoading) {
            _loadProjects();
          }
          if (i == 2 &&
              state.inventory.isEmpty &&
              !state.isInventoryLoading) {
            _loadInventory();
          }
          if (i == 3) {
            if (state.allAttendanceRecords.isEmpty &&
                !state.isAttendanceLoading) {
              _loadAttendance();
            }
            if (state.reports.isEmpty && !state.isReportsLoading) {
              _loadReports();
            }
          }
          if (i == 4) _loadQueue();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.apartment_outlined), label: 'Projects'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined), label: 'Stock'),
          NavigationDestination(
              icon: Icon(Icons.analytics_outlined), label: 'Overviews'),
          NavigationDestination(
              icon: Icon(Icons.verified_user_outlined), label: 'Approvals'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildInventoryReadOnly(AppState state) {
    final totalCount = state.inventory.length;
    final lowStockCount = state.inventory.where((i) => i.isLowStock).length;
    final healthyCount = totalCount - lowStockCount;

    return RefreshIndicator(
      onRefresh: _refreshInventory,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Site Inventory',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Read-only stock levels, project usage & history',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                SummaryCard(
                  title: 'Total Items',
                  value: '$totalCount',
                  subtext: 'Tracked SKUs',
                  accentColor: AppColors.primary,
                ),
                const SizedBox(width: 8),
                SummaryCard(
                  title: 'Healthy',
                  value: '$healthyCount',
                  subtext: 'Above buffer',
                  accentColor: AppColors.success,
                ),
                const SizedBox(width: 8),
                SummaryCard(
                  title: 'Low Stock',
                  value: '$lowStockCount',
                  subtext: 'Needs attention',
                  accentColor: AppColors.error,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (state.isInventoryLoading && state.inventory.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.inventoryError != null && state.inventory.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    Text(
                      state.inventoryError!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _loadInventory,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (state.inventory.isEmpty)
              const EmptyStateCard(
                icon: Icons.inventory_2_outlined,
                title: 'No Inventory Items Yet',
                subtitle: 'Site Managers have not added any materials yet.',
              )
            else
              ...state.inventory.map(
                (item) => InventoryItemCard(
                  item: item,
                  onViewProjects: () =>
                      showMaterialProjectUsageSheet(context, state, item),
                ),
              ),
            const SizedBox(height: 18),
            InventoryLogsSection(state: state),
          ],
        ),
      ),
    );
  }

  Widget _buildHome(AppState state, AppUser user) {
    final pendingOverviews =
        state.adminOverviews.where((o) => o.status == 'Pending Review').length;
    final pendingSignups = state.pendingUsers.length;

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
                  'ADMIN EXECUTIVE PORTAL',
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
                  'Company Overviews & User Role Assignment',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SummaryCard(
                title: 'Projects',
                value: '${state.projects.length}',
                subtext: 'All sites',
                accentColor: AppColors.primary,
              ),
              const SizedBox(width: 8),
              SummaryCard(
                title: 'Overviews',
                value: '$pendingOverviews',
                subtext: 'To review',
                accentColor: AppColors.secondary,
              ),
              const SizedBox(width: 8),
              SummaryCard(
                title: 'New Signups',
                value: '$pendingSignups',
                subtext: 'Role & Gate',
                accentColor: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  title: 'View Projects',
                  onPressed: () => setState(() => _tabIndex = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  title: 'User Approvals',
                  outline: true,
                  onPressed: () {
                    setState(() => _tabIndex = 4);
                    _loadQueue();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProjectsReadOnly(AppState state) {
    return RefreshIndicator(
      onRefresh: _loadProjects,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'All Projects',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const Text(
              'Read-only portfolio & material usage',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            if (state.isProjectsLoading && state.projects.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.projectsError != null && state.projects.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      state.projectsError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      title: 'Retry',
                      onPressed: _loadProjects,
                    ),
                  ],
                ),
              )
            else if (state.projects.isEmpty)
              const EmptyStateCard(
                icon: Icons.apartment_rounded,
                title: 'No Projects Found',
                subtitle: 'Projects created by Site Managers will appear here.',
              )
            else
              ...state.projects.map(
                (p) => ProjectCard(
                  project: p,
                  onViewUsage: () =>
                      showProjectMaterialUsageSheet(context, state, p),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviews(AppState state) {
    return RefreshIndicator(
      onRefresh: _refreshOverviewsTab,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Project Overviews',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const Text(
            'Summaries submitted by Site Managers',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (state.adminOverviews.isEmpty)
            const EmptyStateCard(
              icon: Icons.analytics_outlined,
              title: 'No Overviews Submitted Yet',
              subtitle:
                  'Overviews sent by Site Managers will appear here for Admin review.',
            )
          else
            ...state.adminOverviews.map((ovr) {
              final reviewed = ovr.status == 'Reviewed';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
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
                        Expanded(
                          child: Text(
                            ovr.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: reviewed
                                ? AppColors.successLight
                                : AppColors.amberLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            ovr.status,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: reviewed
                                  ? AppColors.success
                                  : AppColors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'By ${ovr.managerName} • ${ovr.date} at ${ovr.submittedAt}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ovr.summaryNote,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (!reviewed)
                      PrimaryButton(
                        title: 'Mark Reviewed ✓',
                        color: AppColors.success,
                        onPressed: () {
                          state.approveAdminOverview(ovr.id);
                          showAppToast(
                            context,
                            message: 'Overview marked as reviewed.',
                            type: ToastType.success,
                          );
                        },
                      )
                    else
                      Text(
                        'Reviewed at ${ovr.reviewedAt}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Employee Attendance Overview',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Read-only workforce attendance records',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed:
                      state.isAttendanceLoading ? null : _loadAttendance,
                  tooltip: 'Refresh Attendance',
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (state.isAttendanceLoading && state.allAttendanceRecords.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.attendanceError != null &&
                state.allAttendanceRecords.isEmpty)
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
            else if (state.allAttendanceRecords.isEmpty)
              const EmptyStateCard(
                icon: Icons.fingerprint_rounded,
                title: 'No Attendance Records',
                subtitle: 'Employee check-ins will appear here.',
              )
            else
              ...state.allAttendanceRecords.map(
                (a) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              a.employeeName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.successLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              a.status,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (a.employeeEmail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          a.employeeEmail,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        '${a.date} • In: ${a.checkInTime}${a.isCheckedOut ? ' • Out: ${a.checkOutTime}' : ' • Pending check-out'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            ProjectReportsSection(state: state),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleApprovals(AppState state) {
    final signups = state.pendingUsers;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'User Role & Approvals',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Assign Employee or Site Manager role and approve or decline',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: state.isQueueLoading ? null : _loadQueue,
                icon: state.isQueueLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.isQueueLoading && signups.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (signups.isEmpty)
            const EmptyStateCard(
              icon: Icons.verified_user_outlined,
              title: 'No Pending Registrations',
              subtitle:
                  'New user registrations will appear here so Admin can assign a role and approve or decline.',
            )
          else
            ...signups.map((u) {
              final busy = _processingUserIds.contains(u.id);
              final createdDisplay = u.createdAt.length >= 16
                  ? u.createdAt.substring(0, 16).replaceFirst('T', ' ')
                  : u.createdAt;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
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
                        Expanded(
                          child: Text(
                            u.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.navyLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'ID #${u.id}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      u.email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (createdDisplay.isNotEmpty)
                      Text(
                        'Created: $createdDisplay',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Assign Role',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: u.selectedRole,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.inputBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.inputBorder),
                        ),
                      ),
                      items: assignableRoles
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(formatRoleLabel(r)),
                            ),
                          )
                          .toList(),
                      onChanged: busy
                          ? null
                          : (val) {
                              if (val != null) {
                                setState(() => u.selectedRole = val);
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: busy ? null : () => _handleDecision(u, false),
                            child: const Text(
                              'Decline',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: busy ? null : () => _handleDecision(u, true),
                            child: busy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Approve ✓'),
                          ),
                        ),
                      ],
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
