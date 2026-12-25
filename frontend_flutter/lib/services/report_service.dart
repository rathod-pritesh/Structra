import 'dart:typed_data';
import '../constants/api_config.dart';
import 'api_client.dart';

DateTime? _parseOptionalDateTime(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  if (str.isEmpty) return null;
  return DateTime.tryParse(str);
}

class ProjectReportDto {
  final int id;
  final int? projectId;
  final String? projectName;
  final String title;
  final String fileName;
  final String fileType;
  final int fileSize;
  final int? uploadedBy;
  final String uploadedByName;
  final DateTime? createdAt;

  const ProjectReportDto({
    required this.id,
    this.projectId,
    this.projectName,
    required this.title,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
    this.uploadedBy,
    required this.uploadedByName,
    this.createdAt,
  });

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory ProjectReportDto.fromJson(Map<String, dynamic> json) {
    final rawProjectName = json['projectName']?.toString().trim();
    return ProjectReportDto(
      id: (json['id'] as num).toInt(),
      projectId: (json['projectId'] as num?)?.toInt(),
      projectName: (rawProjectName == null || rawProjectName.isEmpty)
          ? null
          : rawProjectName,
      title: (json['title'] ?? '').toString(),
      fileName: (json['fileName'] ?? '').toString(),
      fileType: (json['fileType'] ?? '').toString(),
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      uploadedBy: (json['uploadedBy'] as num?)?.toInt(),
      uploadedByName: (json['uploadedByName'] ?? '').toString(),
      createdAt: _parseOptionalDateTime(json['createdAt']),
    );
  }
}

class ReportService {
  final ApiClient _client;

  ReportService(this._client);

  Future<List<ProjectReportDto>> getReports({int? projectId}) async {
    final path = Uri(
      path: ApiConfig.reports,
      queryParameters:
          projectId != null ? {'projectId': projectId.toString()} : null,
    ).toString();

    final data = await _client.get(path, auth: true);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => ProjectReportDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<ProjectReportDto> uploadReport({
    required String title,
    int? projectId,
    required String fileName,
    Uint8List? fileBytes,
    String? filePath,
  }) async {
    final fields = <String, String>{
      'title': title.trim(),
    };
    if (projectId != null) {
      fields['projectId'] = projectId.toString();
    }

    final data = await _client.postMultipart(
      ApiConfig.reports,
      fields: fields,
      fileField: 'file',
      fileName: fileName,
      fileBytes: fileBytes,
      filePath: filePath,
      auth: true,
    );
    return ProjectReportDto.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Uint8List> downloadReportBytes(int reportId) async {
    return _client.getBytes(ApiConfig.reportDownload(reportId), auth: true);
  }
}
