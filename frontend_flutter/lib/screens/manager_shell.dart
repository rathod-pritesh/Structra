import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../state/app_state.dart';
import '../widgets/structra_widgets.dart';
import 'profile_view.dart';

class ManagerShell extends StatefulWidget {
  final AppState appState;
  final VoidCallback onLogOut;

  const ManagerShell({
    super.key,
    required this.appState,
    required this.onLogOut,
  });

  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  int _tabIndex = 0;

  void _openCreateProjectModal() {
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final deadlineCtrl = TextEditingController();
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                  'Create Project',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(err!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12)),
                  ),
                AuthInput(
                  label: 'Project Name *',
                  placeholder: 'Enter project name',
                  controller: nameCtrl,
                ),
                AuthInput(
                  label: 'Category',
                  placeholder: 'e.g. Commercial Tower',
                  controller: catCtrl,
                ),
                AuthInput(
                  label: 'Location',
                  placeholder: 'Site location',
                  controller: locCtrl,
                ),
                AuthInput(
                  label: 'Target Deadline',
                  placeholder: 'e.g. Dec 2027',
                  controller: deadlineCtrl,
                ),
                PrimaryButton(
                  title: 'Save Project',
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) {
                      setModalState(() => err = 'Project name is required.');
                      return;
                    }
                    widget.appState.createProject(
                      ProjectItem(
                        id: 'PRJ-${DateTime.now().millisecondsSinceEpoch % 10000}',
                        name: nameCtrl.text.trim(),
                        category: catCtrl.text.trim().isEmpty
                            ? 'General Construction'
                            : catCtrl.text.trim(),
                        location: locCtrl.text.trim().isEmpty
                            ? 'Main Site'
                            : locCtrl.text.trim(),
                        progress: 5,
                        status: 'In Progress',
                        deadline: deadlineCtrl.text.trim().isEmpty
                            ? 'TBD'
                            : deadlineCtrl.text.trim(),
                      ),
                    );
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSendOverviewModal() {
    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                  'Send Overview to Admin',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(err!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12)),
                  ),
                AuthInput(
                  label: 'Overview Title *',
                  placeholder: 'e.g. Weekly Site Progress Summary',
                  controller: titleCtrl,
                ),
                AuthInput(
                  label: 'Summary Notes *',
                  placeholder: 'Milestones, blockers, and deadline status...',
                  controller: noteCtrl,
                  maxLines: 3,
                ),
                PrimaryButton(
                  title: 'Submit to Admin →',
                  onPressed: () {
                    if (titleCtrl.text.trim().isEmpty ||
                        noteCtrl.text.trim().isEmpty) {
                      setModalState(() => err = 'Title and summary are required.');
                      return;
                    }
                    widget.appState.sendOverviewToAdmin(
                      title: titleCtrl.text.trim(),
                      summaryNote: noteCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAddStockModal() {
    final nameCtrl = TextEditingController();
    final skuCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    String category = 'Structural';
    String unit = 'Bags';
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                  'Add Material Stock',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(err!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12)),
                  ),
                AuthInput(
                  label: 'Material Name *',
                  placeholder: 'e.g. OPC 53 Cement',
                  controller: nameCtrl,
                ),
                AuthInput(
                  label: 'SKU',
                  placeholder: 'e.g. CEM-053',
                  controller: skuCtrl,
                ),
                Wrap(
                  spacing: 8,
                  children: ['Structural', 'Masonry', 'Electrical'].map((c) {
                    final active = category == c;
                    return ChoiceChip(
                      label: Text(c),
                      selected: active,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : AppColors.textSecondary,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setModalState(() => category = c),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                AuthInput(
                  label: 'Quantity *',
                  placeholder: 'e.g. 100',
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                ),
                Wrap(
                  spacing: 8,
                  children: ['Bags', 'Tons', 'Pieces', 'Liters'].map((u) {
                    final active = unit == u;
                    return ChoiceChip(
                      label: Text(u),
                      selected: active,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : AppColors.textSecondary,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setModalState(() => unit = u),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                AuthInput(
                  label: 'Storage Location',
                  placeholder: 'e.g. Shed A',
                  controller: locCtrl,
                ),
                PrimaryButton(
                  title: 'Add to Inventory',
                  onPressed: () {
                    final qty = double.tryParse(qtyCtrl.text.trim());
                    if (nameCtrl.text.trim().isEmpty || qty == null || qty <= 0) {
                      setModalState(
                          () => err = 'Enter valid material name and quantity.');
                      return;
                    }
                    widget.appState.addInventoryItem(
                      InventoryItem(
                        id: 'MAT-${DateTime.now().millisecondsSinceEpoch % 10000}',
                        name: nameCtrl.text.trim(),
                        sku: skuCtrl.text.trim().isEmpty
                            ? 'SKU-NEW'
                            : skuCtrl.text.trim(),
                        category: category,
                        stock: qty,
                        unit: unit,
                        minBuffer: 10,
                        location: locCtrl.text.trim().isEmpty
                            ? 'Main Store'
                            : locCtrl.text.trim(),
                      ),
                    );
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openDeductModal(InventoryItem item) {
    final qtyCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                Text(
                  'Log Usage: ${item.name}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Available: ${item.stock} ${item.unit}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(err!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12)),
                  ),
                AuthInput(
                  label: 'Quantity Used (${item.unit}) *',
                  placeholder: 'e.g. 10',
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                ),
                AuthInput(
                  label: 'Purpose / Site Area',
                  placeholder: 'e.g. Column slab casting',
                  controller: purposeCtrl,
                ),
                PrimaryButton(
                  title: 'Deduct Stock',
                  onPressed: () {
                    final qty = double.tryParse(qtyCtrl.text.trim());
                    if (qty == null || qty <= 0 || qty > item.stock) {
                      setModalState(() => err =
                          'Enter a valid quantity up to ${item.stock} ${item.unit}.');
                      return;
                    }
                    widget.appState.deductInventoryItem(
                      materialId: item.id,
                      quantity: qty,
                      project: widget.appState.projects.isNotEmpty
                          ? widget.appState.projects.first.name
                          : 'Main Site',
                      purpose: purposeCtrl.text.trim().isEmpty
                          ? 'Site Construction'
                          : purposeCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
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
          _buildHome(state, user),
          _buildProjectsAndReports(state),
          _buildInventory(state),
          _buildTeamAndLeaves(state),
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
          NavigationDestination(icon: Icon(Icons.business_outlined), label: 'Projects'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Stock'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Team'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildHome(AppState state, AppUser user) {
    final pendingLeaves =
        state.leaveRequests.where((l) => l.status == 'Pending').length;
    final pendingSignups = state.pendingUsers
        .where((u) => u.status == 'Pending Manager Login')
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
                  'SITE MANAGER PORTAL',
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
                  'Sites, Inventory, Attendance & Approvals',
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
                subtext: 'Active sites',
                accentColor: AppColors.primary,
              ),
              const SizedBox(width: 8),
              SummaryCard(
                title: 'Approvals',
                value: '${pendingLeaves + pendingSignups}',
                subtext: 'Leave / Users',
                accentColor: AppColors.secondary,
              ),
              const SizedBox(width: 8),
              SummaryCard(
                title: 'Stock Items',
                value: '${state.inventory.length}',
                subtext: 'Tracked',
                accentColor: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  title: '+ Create Project',
                  onPressed: _openCreateProjectModal,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  title: 'Team & Leaves',
                  outline: true,
                  onPressed: () => setState(() => _tabIndex = 3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProjectsAndReports(AppState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Projects & Admin Reports',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _openCreateProjectModal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('New Site'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.projects.isEmpty)
            const EmptyStateCard(
              icon: Icons.apartment_rounded,
              title: 'No Projects Created Yet',
              subtitle: "Tap '+ New Site' to add a construction project.",
            )
          else
            ...state.projects.map(
              (p) => Container(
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
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${p.category} • ${p.location} • Due ${p.deadline}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          PrimaryButton(
            title: 'Send Project Overview to Admin →',
            color: AppColors.secondary,
            onPressed: _openSendOverviewModal,
          ),
        ],
      ),
    );
  }

  Widget _buildInventory(AppState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Site Inventory',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _openAddStockModal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Stock'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.inventory.isEmpty)
            const EmptyStateCard(
              icon: Icons.inventory_2_outlined,
              title: 'No Inventory Items Yet',
              subtitle: "Tap '+ Add Stock' to add construction materials.",
            )
          else
            ...state.inventory.map(
              (item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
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
                            item.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${item.stock} ${item.unit} • ${item.location}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => _openDeductModal(item),
                      child: const Text('Log Usage'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTeamAndLeaves(AppState state) {
    final empSignups = state.pendingUsers
        .where((u) => u.assignedRole == 'Employee' && u.status != 'Pending Admin')
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Employee Leave Requests',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (state.leaveRequests.isEmpty)
            const EmptyStateCard(
              icon: Icons.event_available_rounded,
              title: 'No Leave Requests',
              subtitle: 'Leave requests from Employees will appear here.',
            )
          else
            ...state.leaveRequests.map((l) {
              final pending = l.status == 'Pending';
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
                    Text(
                      '${l.employeeName} • ${l.leaveType}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${l.fromDate} → ${l.toDate} • ${l.reason}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (pending)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => state.reviewLeave(l.id, false),
                              child: const Text(
                                'Reject',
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
                              onPressed: () => state.reviewLeave(l.id, true),
                              child: const Text('Approve ✓'),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        'Status: ${l.status}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: l.status == 'Approved'
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 18),
          const Text(
            'Employee Attendance Log',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (state.attendanceRecords.isEmpty)
            const EmptyStateCard(
              icon: Icons.fingerprint_rounded,
              title: 'No Attendance Marked Yet',
              subtitle: 'Employee check-ins will appear here.',
            )
          else
            ...state.attendanceRecords.map(
              (a) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      a.employeeName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${a.date} • In ${a.checkInTime}${a.checkOutTime != null ? ' / Out ${a.checkOutTime}' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          const Text(
            'Employee Login Approvals',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (empSignups.isEmpty)
            const EmptyStateCard(
              icon: Icons.person_add_alt_1_outlined,
              title: 'No Employee Login Requests',
              subtitle:
                  'Employees assigned by Admin will appear here for Site Manager login approval.',
            )
          else
            ...empSignups.map((u) {
              final pending = u.status == 'Pending Manager Login';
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
                    Text(
                      '${u.name} (${u.assignedRole})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      u.email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (pending)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  state.managerReviewEmployeeLogin(u.id, false),
                              child: const Text('Decline',
                                  style: TextStyle(color: AppColors.error)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  state.managerReviewEmployeeLogin(u.id, true),
                              child: const Text('Approve Login ✓'),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        'Status: ${u.status}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: u.status == 'Active'
                              ? AppColors.success
                              : AppColors.error,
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
