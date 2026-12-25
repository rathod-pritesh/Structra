import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../services/api_client.dart';
import '../services/inventory_service.dart';
import '../services/leave_service.dart';
import '../services/project_service.dart';
import '../state/app_state.dart';
import '../widgets/inventory_widgets.dart';
import '../widgets/project_widgets.dart';
import '../widgets/report_widgets.dart';
import '../widgets/structra_widgets.dart';
import 'profile_view.dart';

const List<String> _projectStatusOptions = [
  'In Progress',
  'On Schedule',
  'Near Completion',
  'Completed',
];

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProjects();
      _loadReports();
      _loadInventory();
      _loadAttendance();
      _loadLeaves();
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

  Future<void> _refreshProjectsAndReports() async {
    await Future.wait([
      _loadProjects(),
      _loadReports(),
    ]);
  }

  Future<void> _loadLeaves({String? status}) async {
    try {
      await widget.appState.fetchAllLeaves(status: status);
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

  Future<void> _refreshTeamAndLeaves() async {
    await Future.wait([
      _loadLeaves(status: widget.appState.selectedLeaveStatusFilter),
      _loadAttendance(),
    ]);
  }

  Future<void> _confirmAndReviewLeave(
    LeaveRequestDto leave,
    bool approve,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Approve Leave Request?' : 'Reject Leave Request?'),
        content: Text(
          '${approve ? 'Approve' : 'Reject'} ${leave.employeeName}\'s ${leave.leaveType} (${formatReadableDate(leave.fromDate)} → ${formatReadableDate(leave.toDate)})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approve ? AppColors.success : AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.appState.reviewLeave(leave.id, approve);
      if (!mounted) return;
      showAppToast(
        context,
        message: approve
            ? 'Leave request approved!'
            : 'Leave request rejected.',
        type: approve ? ToastType.success : ToastType.warning,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
      if (e.statusCode == 404 || e.statusCode == 409) {
        _loadLeaves(status: widget.appState.selectedLeaveStatusFilter);
      }
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Failed to update leave request.',
        type: ToastType.error,
      );
    }
  }

  Future<void> _loadAttendance() async {
    try {
      await widget.appState.fetchAllAttendance();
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

  Future<void> _loadProjects() async {
    try {
      await widget.appState.fetchProjects();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Failed to load projects.',
        type: ToastType.error,
      );
    }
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
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Failed to load inventory.',
        type: ToastType.error,
      );
    }
  }

  Future<void> _refreshInventory() async {
    if (widget.appState.projects.isEmpty) {
      await _loadProjects();
    }
    await _loadInventory();
  }

  void _openCreateProjectModal() {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final deadlineCtrl = TextEditingController();
    String? err;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ListenableBuilder(
          listenable: widget.appState,
          builder: (_, _) {
            final saving = widget.appState.isCreatingProject;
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
                        child: Text(
                          err!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    AuthInput(
                      label: 'Project Name *',
                      placeholder: 'Enter project name',
                      controller: nameCtrl,
                      onChanged: (_) {
                        if (err != null) setModalState(() => err = null);
                      },
                    ),
                    AuthInput(
                      label: 'Location (Area & City) *',
                      placeholder: 'e.g. Navrangpura, Ahmedabad',
                      controller: locCtrl,
                      onChanged: (_) {
                        if (err != null) setModalState(() => err = null);
                      },
                    ),
                    AuthInput(
                      label: 'Target Deadline (Optional)',
                      placeholder: 'e.g. Dec 2027',
                      controller: deadlineCtrl,
                      onChanged: (_) {
                        if (err != null) setModalState(() => err = null);
                      },
                    ),
                    PrimaryButton(
                      title: 'Save Project',
                      loading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final name = nameCtrl.text.trim();
                              final loc = locCtrl.text.trim();
                              final deadline = deadlineCtrl.text.trim();

                              if (name.isEmpty) {
                                setModalState(
                                    () => err = 'Project name is required.');
                                return;
                              }
                              if (name.length > 150) {
                                setModalState(() => err =
                                    'Project name must not exceed 150 characters.');
                                return;
                              }
                              if (loc.isEmpty) {
                                setModalState(
                                    () => err = 'Location is required.');
                                return;
                              }
                              if (loc.length > 150) {
                                setModalState(() => err =
                                    'Location must not exceed 150 characters.');
                                return;
                              }
                              if (deadline.length > 50) {
                                setModalState(() => err =
                                    'Deadline must not exceed 50 characters.');
                                return;
                              }

                              try {
                                await widget.appState.createProject(
                                  name: name,
                                  location: loc,
                                  deadline: deadline.isEmpty ? null : deadline,
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                showAppToast(
                                  context,
                                  message: 'Project created!',
                                  type: ToastType.success,
                                );
                              } on ApiException catch (e) {
                                if (ctx.mounted) {
                                  setModalState(() => err = e.message);
                                }
                                if (mounted) {
                                  showAppToast(
                                    context,
                                    message: e.message,
                                    type: ToastType.error,
                                  );
                                }
                              } catch (_) {
                                if (ctx.mounted) {
                                  setModalState(() =>
                                      err = 'Failed to create project.');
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
      ),
    );
  }

  void _openUpdateProjectModal(ProjectDto project) {
    final locCtrl = TextEditingController(text: project.location);
    final deadlineCtrl = TextEditingController(text: project.deadline);
    int progress = project.progress;
    String status = _projectStatusOptions.contains(project.status)
        ? project.status
        : _projectStatusOptions.first;
    String? err;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ListenableBuilder(
          listenable: widget.appState,
          builder: (_, _) {
            final saving = widget.appState.isUpdatingProject;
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
                      'Update Project',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      project.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (err != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          err!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Progress',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '$progress%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: progress.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: AppColors.secondary,
                      onChanged: saving
                          ? null
                          : (val) =>
                              setModalState(() => progress = val.round()),
                    ),
                    const Text(
                      'Status',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.inputBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.inputBorder),
                        ),
                      ),
                      items: _projectStatusOptions
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: saving
                          ? null
                          : (val) {
                              if (val != null) setModalState(() => status = val);
                            },
                    ),
                    const SizedBox(height: 14),
                    AuthInput(
                      label: 'Location',
                      placeholder: 'Site location',
                      controller: locCtrl,
                    ),
                    AuthInput(
                      label: 'Deadline',
                      placeholder: 'e.g. Dec 2027',
                      controller: deadlineCtrl,
                    ),
                    PrimaryButton(
                      title: 'Save Changes',
                      loading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final newLoc = locCtrl.text.trim();
                              final newDeadline = deadlineCtrl.text.trim();

                              if (newLoc.isEmpty) {
                                setModalState(
                                    () => err = 'Location cannot be empty.');
                                return;
                              }
                              if (newLoc.length > 150) {
                                setModalState(() => err =
                                    'Location must not exceed 150 characters.');
                                return;
                              }
                              if (newDeadline.length > 50) {
                                setModalState(() => err =
                                    'Deadline must not exceed 50 characters.');
                                return;
                              }

                              final int? changedProgress =
                                  progress != project.progress ? progress : null;
                              final String? changedStatus =
                                  status != project.status ? status : null;
                              final String? changedLocation =
                                  newLoc != project.location ? newLoc : null;
                              final String? changedDeadline =
                                  newDeadline != project.deadline
                                      ? newDeadline
                                      : null;

                              if (changedProgress == null &&
                                  changedStatus == null &&
                                  changedLocation == null &&
                                  changedDeadline == null) {
                                Navigator.pop(ctx);
                                showAppToast(
                                  context,
                                  message: 'No changes made.',
                                  type: ToastType.info,
                                );
                                return;
                              }

                              try {
                                await widget.appState.updateProject(
                                  id: project.id,
                                  progress: changedProgress,
                                  status: changedStatus,
                                  location: changedLocation,
                                  deadline: changedDeadline,
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                showAppToast(
                                  context,
                                  message: 'Project updated!',
                                  type: ToastType.success,
                                );
                              } on ApiException catch (e) {
                                if (ctx.mounted) {
                                  setModalState(() => err = e.message);
                                }
                                if (mounted) {
                                  showAppToast(
                                    context,
                                    message: e.message,
                                    type: ToastType.error,
                                  );
                                }
                              } catch (_) {
                                if (ctx.mounted) {
                                  setModalState(
                                      () => err = 'Failed to update project.');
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
      ),
    );
  }

  void _openUploadReportModal() {
    final titleCtrl = TextEditingController();
    int? selectedProjectId;
    String? pickedFileName;
    Uint8List? pickedBytes;
    String? pickedPath;
    int? pickedSize;
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AnimatedBuilder(
          animation: widget.appState,
          builder: (_, _) {
            final uploading = widget.appState.isUploadingReport;
            final projects = widget.appState.projects;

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
                      'Upload Project Report',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'PDF, DOC, or DOCX (max 5 MB supported) · Visible to Admin',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (err != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          err!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    AuthInput(
                      label: 'Report Title *',
                      placeholder: 'e.g. Week 3 Concrete Pour Inspection',
                      controller: titleCtrl,
                    ),
                    const Text(
                      'Project (Optional)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue:
                          projects.any((p) => p.id == selectedProjectId)
                              ? selectedProjectId
                              : null,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.inputBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.inputBorder),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('General Report (No specific project)'),
                        ),
                        ...projects.map(
                          (p) => DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text(p.name, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: uploading
                          ? null
                          : (val) =>
                              setModalState(() => selectedProjectId = val),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: uploading
                          ? null
                          : () async {
                              final result = await FilePicker.pickFiles(
                                type: FileType.custom,
                                allowedExtensions: const ['pdf', 'doc', 'docx'],
                                withData: true,
                              );
                              if (result != null && result.files.isNotEmpty) {
                                final f = result.files.single;
                                if (f.size > 5 * 1024 * 1024) {
                                  setModalState(() {
                                    pickedFileName = null;
                                    pickedBytes = null;
                                    pickedPath = null;
                                    pickedSize = null;
                                    err =
                                        'File exceeds 5 MB max limit. Please choose a smaller file.';
                                  });
                                  return;
                                }
                                setModalState(() {
                                  pickedFileName = f.name;
                                  pickedBytes = f.bytes;
                                  pickedPath = f.path;
                                  pickedSize = f.size;
                                  err = null;
                                });
                              }
                            },
                      icon: const Icon(Icons.attach_file_rounded),
                      label: Text(
                        pickedFileName ?? 'Choose PDF / DOC / DOCX File',
                      ),
                    ),
                    if (pickedFileName != null && pickedSize != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Selected: $pickedFileName (${(pickedSize! / 1024).toStringAsFixed(1)} KB)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      title: 'Upload Report →',
                      loading: uploading,
                      onPressed: uploading
                          ? null
                          : () async {
                              final title = titleCtrl.text.trim();
                              if (title.isEmpty) {
                                setModalState(
                                    () => err = 'Report title is required.');
                                return;
                              }
                              if (pickedFileName == null ||
                                  (pickedBytes == null &&
                                      (pickedPath == null ||
                                          pickedPath!.isEmpty))) {
                                setModalState(() => err =
                                    'Please select a PDF, DOC, or DOCX file.');
                                return;
                              }

                              setModalState(() => err = null);
                              try {
                                await widget.appState.uploadReport(
                                  title: title,
                                  projectId: selectedProjectId,
                                  fileName: pickedFileName!,
                                  fileBytes: pickedBytes,
                                  filePath: pickedPath,
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                showAppToast(
                                  context,
                                  message: 'Report uploaded successfully!',
                                  type: ToastType.success,
                                );
                              } on ApiException catch (e) {
                                if (ctx.mounted) {
                                  setModalState(() => err = e.message);
                                }
                              } catch (_) {
                                if (ctx.mounted) {
                                  setModalState(() =>
                                      err = 'Failed to upload report.');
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
                    showAppToast(
                      context,
                      message: 'Overview sent to Admin!',
                      type: ToastType.success,
                    );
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
    final minBufferCtrl = TextEditingController();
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
        builder: (ctx, setModalState) => AnimatedBuilder(
          animation: widget.appState,
          builder: (_, _) {
            final saving = widget.appState.isAddingInventory;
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
                        child: Text(
                          err!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    AuthInput(
                      label: 'Material Name *',
                      placeholder: 'e.g. OPC 53 Cement',
                      controller: nameCtrl,
                    ),
                    AuthInput(
                      label: 'SKU *',
                      placeholder: 'e.g. CEM-UT-50',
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
                            color:
                                active ? Colors.white : AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          onSelected: saving
                              ? null
                              : (_) => setModalState(() => category = c),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    AuthInput(
                      label: 'Initial Stock *',
                      placeholder: 'e.g. 100',
                      controller: qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                    Wrap(
                      spacing: 8,
                      children:
                          ['Bags', 'Tons', 'Pieces', 'Liters'].map((u) {
                        final active = unit == u;
                        return ChoiceChip(
                          label: Text(u),
                          selected: active,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color:
                                active ? Colors.white : AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          onSelected: saving
                              ? null
                              : (_) => setModalState(() => unit = u),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    AuthInput(
                      label: 'Min Buffer (Optional, default 10)',
                      placeholder: '10',
                      controller: minBufferCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                    AuthInput(
                      label: 'Storage Location *',
                      placeholder: 'e.g. Godown 1 - Navrangpura Site',
                      controller: locCtrl,
                    ),
                    PrimaryButton(
                      title: 'Add to Inventory',
                      loading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final name = nameCtrl.text.trim();
                              final sku = skuCtrl.text.trim();
                              final loc = locCtrl.text.trim();
                              final qty = double.tryParse(qtyCtrl.text.trim());
                              final bufferText = minBufferCtrl.text.trim();
                              final double? minBuffer = bufferText.isEmpty
                                  ? null
                                  : double.tryParse(bufferText);

                              if (name.isEmpty) {
                                setModalState(
                                    () => err = 'Material name is required.');
                                return;
                              }
                              if (name.length > 150) {
                                setModalState(() => err =
                                    'Material name must not exceed 150 characters.');
                                return;
                              }
                              if (sku.isEmpty) {
                                setModalState(() => err = 'SKU is required.');
                                return;
                              }
                              if (sku.length > 80) {
                                setModalState(() =>
                                    err = 'SKU must not exceed 80 characters.');
                                return;
                              }
                              if (category.length > 60) {
                                setModalState(() => err =
                                    'Category must not exceed 60 characters.');
                                return;
                              }
                              if (qty == null || qty <= 0) {
                                setModalState(() => err =
                                    'Enter a valid stock quantity greater than 0.');
                                return;
                              }
                              if (unit.length > 40) {
                                setModalState(() => err =
                                    'Unit must not exceed 40 characters.');
                                return;
                              }
                              if (bufferText.isNotEmpty &&
                                  (minBuffer == null || minBuffer < 0)) {
                                setModalState(() =>
                                    err = 'Min buffer cannot be negative.');
                                return;
                              }
                              if (loc.isEmpty) {
                                setModalState(() =>
                                    err = 'Storage location is required.');
                                return;
                              }
                              if (loc.length > 150) {
                                setModalState(() => err =
                                    'Location must not exceed 150 characters.');
                                return;
                              }

                              setModalState(() => err = null);
                              try {
                                await widget.appState.addInventoryItem(
                                  name: name,
                                  sku: sku,
                                  category: category,
                                  stock: qty,
                                  unit: unit,
                                  minBuffer: minBuffer,
                                  location: loc,
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                showAppToast(
                                  context,
                                  message: 'Material added to stock!',
                                  type: ToastType.success,
                                );
                              } on ApiException catch (e) {
                                if (ctx.mounted) {
                                  setModalState(() => err = e.message);
                                }
                                if (mounted) {
                                  showAppToast(
                                    context,
                                    message: e.message,
                                    type: ToastType.error,
                                  );
                                }
                              } catch (_) {
                                if (ctx.mounted) {
                                  setModalState(() =>
                                      err = 'Failed to add material stock.');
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
      ),
    );
  }

  void _openDeductModal(InventoryItemDto item) {
    final qtyCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();
    int? selectedProjectId = widget.appState.projects.isNotEmpty
        ? widget.appState.projects.first.id
        : null;
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AnimatedBuilder(
          animation: widget.appState,
          builder: (_, _) {
            final saving = widget.appState.isDeductingInventory;
            final projects = widget.appState.projects;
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
                    Text(
                      'Log Usage: ${item.name}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Available: ${formatQuantity(item.stock)} ${item.unit}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (projects.isEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'No projects available. Create a project first before logging material usage.',
                          style: TextStyle(
                            color: AppColors.error,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (err != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          err!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (projects.isNotEmpty) ...[
                      const Text(
                        'Project *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        initialValue:
                            projects.any((p) => p.id == selectedProjectId)
                                ? selectedProjectId
                                : projects.first.id,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.inputBorder),
                          ),
                        ),
                        items: projects
                            .map(
                              (p) => DropdownMenuItem<int>(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: saving
                            ? null
                            : (val) =>
                                setModalState(() => selectedProjectId = val),
                      ),
                      const SizedBox(height: 12),
                    ],
                    AuthInput(
                      label: 'Quantity Used (${item.unit}) *',
                      placeholder: 'e.g. 10',
                      controller: qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                    AuthInput(
                      label: 'Purpose / Site Area *',
                      placeholder: 'e.g. First floor column concreting',
                      controller: purposeCtrl,
                    ),
                    PrimaryButton(
                      title: 'Deduct Stock',
                      loading: saving,
                      onPressed: (saving || projects.isEmpty)
                          ? null
                          : () async {
                              final projectId = selectedProjectId ??
                                  (projects.isNotEmpty
                                      ? projects.first.id
                                      : null);
                              final qty = double.tryParse(qtyCtrl.text.trim());
                              final purpose = purposeCtrl.text.trim();

                              if (projectId == null) {
                                setModalState(
                                    () => err = 'Please select a project.');
                                return;
                              }
                              if (qty == null || qty <= 0 || qty > item.stock) {
                                setModalState(() => err =
                                    'Enter a valid quantity up to ${formatQuantity(item.stock)} ${item.unit}.');
                                return;
                              }
                              if (purpose.isEmpty) {
                                setModalState(
                                    () => err = 'Purpose is required.');
                                return;
                              }
                              if (purpose.length > 300) {
                                setModalState(() => err =
                                    'Purpose must not exceed 300 characters.');
                                return;
                              }

                              setModalState(() => err = null);
                              try {
                                await widget.appState.deductInventoryItem(
                                  materialId: item.id,
                                  quantity: qty,
                                  projectId: projectId,
                                  purpose: purpose,
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                showAppToast(
                                  context,
                                  message: 'Stock usage logged.',
                                  type: ToastType.success,
                                );
                              } on ApiException catch (e) {
                                if (ctx.mounted) {
                                  setModalState(() => err = e.message);
                                }
                                if (mounted) {
                                  showAppToast(
                                    context,
                                    message: e.message,
                                    type: ToastType.error,
                                  );
                                }
                              } catch (_) {
                                if (ctx.mounted) {
                                  setModalState(() =>
                                      err = 'Failed to log stock usage.');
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
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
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
            if (state.allLeaveRequests.isEmpty && !state.isLeavesLoading) {
              _loadLeaves(status: state.selectedLeaveStatusFilter);
            }
          }
        },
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
        state.allLeaveRequests.where((l) => l.status == 'PENDING').length;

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
                title: 'Leave Queue',
                value: '$pendingLeaves',
                subtext: 'Pending',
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
    return RefreshIndicator(
      onRefresh: _refreshProjectsAndReports,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Projects & Overviews',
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
                title: 'No Projects Created Yet',
                subtitle: "Tap '+ New Site' to create a construction project.",
              )
            else
              ...state.projects.map(
                (p) => ProjectCard(
                  project: p,
                  onViewUsage: () =>
                      showProjectMaterialUsageSheet(context, state, p),
                  onUpdate: () => _openUpdateProjectModal(p),
                ),
              ),
            const SizedBox(height: 18),
            PrimaryButton(
              title: 'Send Project Overview to Admin (Demo) →',
              color: AppColors.secondary,
              onPressed: _openSendOverviewModal,
            ),
            const SizedBox(height: 24),
            ProjectReportsSection(
              state: state,
              onUploadPressed: _openUploadReportModal,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventory(AppState state) {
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
                subtitle: "Tap '+ Add Stock' to add construction materials.",
              )
            else
              ...state.inventory.map(
                (item) => InventoryItemCard(
                  item: item,
                  onViewProjects: () =>
                      showMaterialProjectUsageSheet(context, state, item),
                  onLogUsage: () => _openDeductModal(item),
                ),
              ),
            const SizedBox(height: 18),
            InventoryLogsSection(state: state),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamAndLeaves(AppState state) {
    final selectedStatus = state.selectedLeaveStatusFilter;

    return RefreshIndicator(
      onRefresh: _refreshTeamAndLeaves,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Employee Leave Requests',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  onPressed: state.isLeavesLoading
                      ? null
                      : () => _loadLeaves(status: selectedStatus),
                  tooltip: 'Refresh Leaves',
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: selectedStatus == null,
                  onSelected: (_) => _loadLeaves(status: null),
                ),
                ...['PENDING', 'APPROVED', 'REJECTED'].map(
                  (status) => ChoiceChip(
                    label: Text(status),
                    selected: selectedStatus == status,
                    onSelected: (_) => _loadLeaves(status: status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (state.isLeavesLoading && state.allLeaveRequests.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.leavesError != null &&
                state.allLeaveRequests.isEmpty)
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
                      onPressed: () => _loadLeaves(status: selectedStatus),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (state.allLeaveRequests.isEmpty)
              const EmptyStateCard(
                icon: Icons.event_available_rounded,
                title: 'No Leave Requests',
                subtitle: 'Leave requests from Employees will appear here.',
              )
            else
              ...state.allLeaveRequests.map((l) {
                final pending = l.isPending;
                final reviewing = state.reviewingLeaveIds.contains(l.id);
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
                          Expanded(
                            child: Text(
                              '${l.employeeName} • ${l.leaveType}',
                              style: const TextStyle(
                                fontSize: 14,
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
                              color: l.isApproved
                                  ? AppColors.successLight
                                  : l.isRejected
                                      ? AppColors.errorLight
                                      : AppColors.amberLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              l.status,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: l.isApproved
                                    ? AppColors.success
                                    : l.isRejected
                                        ? AppColors.error
                                        : AppColors.secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (l.employeeEmail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          l.employeeEmail,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        '${formatReadableDate(l.fromDate)} → ${formatReadableDate(l.toDate)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.reason,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Applied ${formatReadableDate(l.appliedAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (pending) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: reviewing
                                    ? null
                                    : () => _confirmAndReviewLeave(l, false),
                                child: Text(
                                  reviewing ? '...' : 'Reject',
                                  style: const TextStyle(color: AppColors.error),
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
                                onPressed: reviewing
                                    ? null
                                    : () => _confirmAndReviewLeave(l, true),
                                child: Text(
                                    reviewing ? 'Saving...' : 'Approve ✓'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              }),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Employee Attendance Log',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  onPressed:
                      state.isAttendanceLoading ? null : _loadAttendance,
                  tooltip: 'Refresh Attendance',
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
                title: 'No Attendance Marked Yet',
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
          ],
        ),
      ),
    );
  }
}
