import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../constants/app_colors.dart';
import '../services/api_client.dart';
import '../services/report_service.dart';
import '../state/app_state.dart';
import 'structra_widgets.dart';

String _formatReportDate(DateTime? dt) {
  if (dt == null) return '—';
  final local = dt.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}

class ProjectReportsSection extends StatelessWidget {
  final AppState state;
  final VoidCallback? onUploadPressed;

  const ProjectReportsSection({
    super.key,
    required this.state,
    this.onUploadPressed,
  });

  Future<void> _downloadAndOpen(
    BuildContext context,
    ProjectReportDto report,
  ) async {
    try {
      final bytes = await state.downloadReportBytes(report.id);
      final dir = await getTemporaryDirectory();
      final safeName = report.fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final file = File('${dir.path}${Platform.pathSeparator}$safeName');
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path);
      if (!context.mounted) return;
      if (result.type != ResultType.done) {
        showAppToast(
          context,
          message: 'Saved ${report.fileName} (${result.message}).',
          type: ToastType.info,
        );
      }
    } on ApiException catch (e) {
      if (!context.mounted) return;
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!context.mounted) return;
      showAppToast(
        context,
        message: 'Failed to download report.',
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedProjectId = state.selectedReportProjectId;

    return Column(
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
                    'Project Reports',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'PDF, DOC & DOCX site reports',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: state.isReportsLoading
                  ? null
                  : () => state
                      .fetchReports(projectId: selectedProjectId)
                      .catchError((_) {}),
              tooltip: 'Refresh Reports',
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
            if (onUploadPressed != null)
              ElevatedButton.icon(
                onPressed: onUploadPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Upload Report'),
              ),
          ],
        ),
        if (state.projects.isNotEmpty) ...[
          const SizedBox(height: 10),
          DropdownButtonFormField<int?>(
            initialValue: state.projects.any((p) => p.id == selectedProjectId)
                ? selectedProjectId
                : null,
            decoration: const InputDecoration(
              labelText: 'Filter by Project',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('All Projects'),
              ),
              ...state.projects.map(
                (p) => DropdownMenuItem<int?>(
                  value: p.id,
                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (val) =>
                state.fetchReports(projectId: val).catchError((_) {}),
          ),
        ],
        const SizedBox(height: 12),
        if (state.isReportsLoading && state.reports.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (state.reportsError != null && state.reports.isEmpty)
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
                  state.reportsError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => state
                      .fetchReports(projectId: selectedProjectId)
                      .catchError((_) {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (state.reports.isEmpty)
          const EmptyStateCard(
            icon: Icons.description_outlined,
            title: 'No Reports Uploaded Yet',
            subtitle: 'Site Manager PDF/DOC reports will appear here.',
          )
        else
          ...state.reports.map((report) {
            final downloading = state.downloadingReportIds.contains(report.id);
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
                    children: [
                      Expanded(
                        child: Text(
                          report.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.navyLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          report.fileType,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    report.projectName ?? 'General Report',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${report.fileName} · ${report.formattedSize}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'By ${report.uploadedByName} · ${_formatReportDate(report.createdAt)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: downloading
                            ? null
                            : () => _downloadAndOpen(context, report),
                        icon: downloading
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.download_rounded, size: 16),
                        label: Text(downloading ? 'Opening...' : 'Open'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
