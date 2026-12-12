import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../constants/roles.dart';
import '../state/app_state.dart';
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
          _buildOverviews(state),
          _buildManagerApprovals(state),
          ProfileView(user: user, onLogOut: widget.onLogOut),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.navyLight,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.analytics_outlined), label: 'Overviews'),
          NavigationDestination(
              icon: Icon(Icons.verified_user_outlined), label: 'Approvals'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildHome(AppState state, AppUser user) {
    final pendingOverviews =
        state.adminOverviews.where((o) => o.status == 'Pending Review').length;
    final pendingSignups = state.pendingUsers
        .where((u) => u.status == 'Pending Admin')
        .length;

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
                  'Company Overviews & Site Manager Approvals',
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
                  title: 'Review Overviews',
                  onPressed: () => setState(() => _tabIndex = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  title: 'User Approvals',
                  outline: true,
                  onPressed: () => setState(() => _tabIndex = 2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviews(AppState state) {
    return SingleChildScrollView(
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
                        onPressed: () => state.approveAdminOverview(ovr.id),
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
        ],
      ),
    );
  }

  Widget _buildManagerApprovals(AppState state) {
    final signups = state.pendingUsers;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'User Role & Approvals',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const Text(
            'Assign Employee or Site Manager role and approve or decline',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (signups.isEmpty)
            const EmptyStateCard(
              icon: Icons.verified_user_outlined,
              title: 'No Pending Registrations',
              subtitle:
                  'New user registrations will appear here so Admin can assign a role and approve or decline.',
            )
          else
            ...signups.map((u) {
              final isPendingAdmin = u.status == 'Pending Admin';
              final isActive = u.status == 'Active';
              final isDeclined = u.status == 'Declined';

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
                            color: isActive
                                ? AppColors.successLight
                                : isDeclined
                                    ? AppColors.errorLight
                                    : AppColors.amberLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            u.status,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isActive
                                  ? AppColors.success
                                  : isDeclined
                                      ? AppColors.error
                                      : AppColors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${u.email} • Requested at ${u.requestedAt}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (isPendingAdmin) ...[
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
                        initialValue: u.assignedRole,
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
                            .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => u.assignedRole = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => state.adminReviewUser(
                                userId: u.id,
                                assignedRole: u.assignedRole,
                                approve: false,
                              ),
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
                              onPressed: () => state.adminReviewUser(
                                userId: u.id,
                                assignedRole: u.assignedRole,
                                approve: true,
                              ),
                              child: const Text('Approve ✓'),
                            ),
                          ),
                        ],
                      ),
                    ] else
                      Text(
                        'Assigned Role: ${u.assignedRole}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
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
