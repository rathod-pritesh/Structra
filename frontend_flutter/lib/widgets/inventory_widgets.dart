import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../services/inventory_service.dart';
import '../services/project_service.dart';
import '../state/app_state.dart';
import 'structra_widgets.dart';

String formatQuantity(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

String formatInventoryDateTime(DateTime? dt) {
  if (dt == null) return '—';
  final local = dt.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}

class InventoryItemCard extends StatelessWidget {
  final InventoryItemDto item;
  final VoidCallback onViewProjects;
  final VoidCallback? onLogUsage;

  const InventoryItemCard({
    super.key,
    required this.item,
    required this.onViewProjects,
    this.onLogUsage,
  });

  @override
  Widget build(BuildContext context) {
    final lowStock = item.isLowStock;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: lowStock
              ? AppColors.error.withValues(alpha: 0.45)
              : AppColors.inputBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.sku} · ${item.category}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: lowStock
                      ? AppColors.errorLight
                      : AppColors.successLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  lowStock ? 'Low Stock' : 'In Stock',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: lowStock ? AppColors.error : AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Available: ${formatQuantity(item.stock)} ${item.unit}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: lowStock ? AppColors.error : AppColors.primary,
                  ),
                ),
              ),
              Text(
                'Min Buffer: ${formatQuantity(item.minBuffer)} ${item.unit}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  item.location,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: onViewProjects,
                icon: const Icon(Icons.apartment_rounded, size: 16),
                label: const Text('Used in Projects'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.inputBorder),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onLogUsage != null) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: item.stock > 0 ? onLogUsage : null,
                  icon: const Icon(Icons.remove_circle_outline, size: 16),
                  label: const Text('Log Usage'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showMaterialProjectUsageSheet(
  BuildContext context,
  AppState state,
  InventoryItemDto item,
) async {
  state.fetchMaterialProjectUsage(item.id);
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => AnimatedBuilder(
      animation: state,
      builder: (_, _) {
        final usage = state.selectedMaterialProjectUsage;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${item.sku} · Usage by Project',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 14),
              if (state.isMaterialUsageLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.materialUsageError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      Text(
                        state.materialUsageError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () =>
                            state.fetchMaterialProjectUsage(item.id),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (usage.isEmpty)
                const EmptyStateCard(
                  icon: Icons.apartment_outlined,
                  title: 'No project usage yet',
                  subtitle:
                      'This material has not been deducted for any project.',
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: usage.length,
                    separatorBuilder: (_, _) => const Divider(height: 12),
                    itemBuilder: (_, index) {
                      final entry = usage[index];
                      return Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.apartment_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.projectName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '${formatQuantity(entry.totalQuantity)} ${entry.unit}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

enum InventoryLogFilterMode { all, byProject, byMaterial }

class InventoryLogsSection extends StatefulWidget {
  final AppState state;

  const InventoryLogsSection({super.key, required this.state});

  @override
  State<InventoryLogsSection> createState() => _InventoryLogsSectionState();
}

class _InventoryLogsSectionState extends State<InventoryLogsSection> {
  InventoryLogFilterMode _mode = InventoryLogFilterMode.all;
  int? _selectedProjectId;
  int? _selectedMaterialId;

  void _applyFilter(InventoryLogFilterMode mode) {
    setState(() {
      _mode = mode;
      if (mode == InventoryLogFilterMode.all) {
        _selectedProjectId = null;
        _selectedMaterialId = null;
      } else if (mode == InventoryLogFilterMode.byProject) {
        _selectedMaterialId = null;
        if (_selectedProjectId == null && widget.state.projects.isNotEmpty) {
          _selectedProjectId = widget.state.projects.first.id;
        }
      } else if (mode == InventoryLogFilterMode.byMaterial) {
        _selectedProjectId = null;
        if (_selectedMaterialId == null && widget.state.inventory.isNotEmpty) {
          _selectedMaterialId = widget.state.inventory.first.id;
        }
      }
    });

    if (mode == InventoryLogFilterMode.all) {
      widget.state.fetchInventoryLogs().catchError((_) {});
    } else if (mode == InventoryLogFilterMode.byProject &&
        _selectedProjectId != null) {
      widget.state
          .fetchInventoryLogs(projectId: _selectedProjectId)
          .catchError((_) {});
    } else if (mode == InventoryLogFilterMode.byMaterial &&
        _selectedMaterialId != null) {
      widget.state
          .fetchInventoryLogs(materialId: _selectedMaterialId)
          .catchError((_) {});
    }
  }

  void _reloadCurrentFilter() {
    if (_mode == InventoryLogFilterMode.byProject &&
        _selectedProjectId != null) {
      widget.state
          .fetchInventoryLogs(projectId: _selectedProjectId)
          .catchError((_) {});
    } else if (_mode == InventoryLogFilterMode.byMaterial &&
        _selectedMaterialId != null) {
      widget.state
          .fetchInventoryLogs(materialId: _selectedMaterialId)
          .catchError((_) {});
    } else {
      widget.state.fetchInventoryLogs().catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final logs = state.inventoryLog;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Usage History',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Filter by either project or material',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _mode == InventoryLogFilterMode.all,
              onSelected: (_) => _applyFilter(InventoryLogFilterMode.all),
            ),
            ChoiceChip(
              label: const Text('By Project'),
              selected: _mode == InventoryLogFilterMode.byProject,
              onSelected: (_) => _applyFilter(InventoryLogFilterMode.byProject),
            ),
            ChoiceChip(
              label: const Text('By Material'),
              selected: _mode == InventoryLogFilterMode.byMaterial,
              onSelected: (_) =>
                  _applyFilter(InventoryLogFilterMode.byMaterial),
            ),
          ],
        ),
        if (_mode == InventoryLogFilterMode.byProject) ...[
          const SizedBox(height: 10),
          if (state.projects.isEmpty)
            const Text(
              'No projects available to filter.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            )
          else
            DropdownButtonFormField<int>(
              initialValue:
                  state.projects.any((p) => p.id == _selectedProjectId)
                      ? _selectedProjectId
                      : null,
              decoration: const InputDecoration(
                labelText: 'Select Project',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: state.projects
                  .map(
                    (p) => DropdownMenuItem<int>(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() => _selectedProjectId = val);
                if (val != null) {
                  state.fetchInventoryLogs(projectId: val).catchError((_) {});
                }
              },
            ),
        ],
        if (_mode == InventoryLogFilterMode.byMaterial) ...[
          const SizedBox(height: 10),
          if (state.inventory.isEmpty)
            const Text(
              'No materials available to filter.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            )
          else
            DropdownButtonFormField<int>(
              initialValue:
                  state.inventory.any((m) => m.id == _selectedMaterialId)
                      ? _selectedMaterialId
                      : null,
              decoration: const InputDecoration(
                labelText: 'Select Material',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: state.inventory
                  .map(
                    (m) => DropdownMenuItem<int>(
                      value: m.id,
                      child: Text(m.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() => _selectedMaterialId = val);
                if (val != null) {
                  state.fetchInventoryLogs(materialId: val).catchError((_) {});
                }
              },
            ),
        ],
        const SizedBox(height: 12),
        if (state.isInventoryLogsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.inventoryLogsError != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Text(
                  state.inventoryLogsError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _reloadCurrentFilter,
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (logs.isEmpty)
          const EmptyStateCard(
            icon: Icons.history_rounded,
            title: 'No usage logs yet',
            subtitle: 'Material deductions will appear here.',
          )
        else
          ...logs.map((log) => _InventoryLogCard(log: log)),
      ],
    );
  }
}

class _InventoryLogCard extends StatelessWidget {
  final InventoryLogDto log;

  const _InventoryLogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    return Container(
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
            children: [
              Expanded(
                child: Text(
                  log.materialName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '-${formatQuantity(log.quantity)} ${log.unit}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            log.projectName ?? 'Unassigned Project',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            log.purpose,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'By ${log.loggedByName.isNotEmpty ? log.loggedByName : 'Unknown'}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
              Text(
                formatInventoryDateTime(log.createdAt),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
