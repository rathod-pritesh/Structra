import '../constants/api_config.dart';
import 'api_client.dart';

DateTime? _tryParseDateTime(dynamic raw) {
  if (raw == null) return null;
  final str = raw.toString().trim();
  if (str.isEmpty) return null;
  return DateTime.tryParse(str);
}

class ProjectDto {
  final int id;
  final String name;
  final String location;
  final int progress;
  final String status;
  final String deadline;
  final int? createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ProjectDto({
    required this.id,
    required this.name,
    required this.location,
    required this.progress,
    required this.status,
    required this.deadline,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory ProjectDto.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    if (idRaw is! num) {
      throw const FormatException('Project id is required');
    }
    final nameRaw = json['name']?.toString();
    final locationRaw = json['location']?.toString();
    if (nameRaw == null || nameRaw.isEmpty || locationRaw == null) {
      throw const FormatException('Project name and location are required');
    }

    final progressRaw = json['progress'];
    final parsedProgress = progressRaw is num
        ? progressRaw.toInt().clamp(0, 100)
        : (int.tryParse(progressRaw?.toString() ?? '') ?? 0).clamp(0, 100);

    final createdByRaw = json['createdBy'];

    return ProjectDto(
      id: idRaw.toInt(),
      name: nameRaw,
      location: locationRaw,
      progress: parsedProgress,
      status: (json['status'] ?? 'In Progress').toString(),
      deadline: (json['deadline'] ?? 'TBD').toString(),
      createdBy: createdByRaw is num ? createdByRaw.toInt() : null,
      createdAt: _tryParseDateTime(json['createdAt']),
      updatedAt: _tryParseDateTime(json['updatedAt']),
    );
  }
}

class MaterialUsageItemDto {
  final int materialId;
  final String materialName;
  final String sku;
  final String category;
  final String unit;
  final double totalQuantityUsed;

  const MaterialUsageItemDto({
    required this.materialId,
    required this.materialName,
    required this.sku,
    required this.category,
    required this.unit,
    required this.totalQuantityUsed,
  });

  factory MaterialUsageItemDto.fromJson(Map<String, dynamic> json) {
    final matIdRaw = json['materialId'];
    final qtyRaw = json['totalQuantityUsed'];
    if (matIdRaw is! num || qtyRaw is! num) {
      throw const FormatException('Invalid material usage item');
    }
    return MaterialUsageItemDto(
      materialId: matIdRaw.toInt(),
      materialName: (json['materialName'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      unit: (json['unit'] ?? '').toString(),
      totalQuantityUsed: qtyRaw.toDouble(),
    );
  }
}

class InventoryLogDto {
  final int id;
  final int materialId;
  final String materialName;
  final double quantity;
  final String unit;
  final int? projectId;
  final String? projectName;
  final String purpose;
  final int? loggedBy;
  final String loggedByName;
  final DateTime? createdAt;

  const InventoryLogDto({
    required this.id,
    required this.materialId,
    required this.materialName,
    required this.quantity,
    required this.unit,
    this.projectId,
    this.projectName,
    required this.purpose,
    this.loggedBy,
    required this.loggedByName,
    this.createdAt,
  });

  factory InventoryLogDto.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final matIdRaw = json['materialId'];
    final qtyRaw = json['quantity'];
    if (idRaw is! num || matIdRaw is! num || qtyRaw is! num) {
      throw const FormatException('Invalid inventory log item');
    }
    final projectIdRaw = json['projectId'];
    final loggedByRaw = json['loggedBy'];

    return InventoryLogDto(
      id: idRaw.toInt(),
      materialId: matIdRaw.toInt(),
      materialName: (json['materialName'] ?? '').toString(),
      quantity: qtyRaw.toDouble(),
      unit: (json['unit'] ?? '').toString(),
      projectId: projectIdRaw is num ? projectIdRaw.toInt() : null,
      projectName: json['projectName']?.toString(),
      purpose: (json['purpose'] ?? '').toString(),
      loggedBy: loggedByRaw is num ? loggedByRaw.toInt() : null,
      loggedByName: (json['loggedByName'] ?? 'Unknown').toString(),
      createdAt: _tryParseDateTime(json['createdAt']),
    );
  }
}

class ProjectInventorySummaryDto {
  final int projectId;
  final String projectName;
  final List<MaterialUsageItemDto> materialsUsed;
  final List<InventoryLogDto> recentLogs;

  const ProjectInventorySummaryDto({
    required this.projectId,
    required this.projectName,
    required this.materialsUsed,
    required this.recentLogs,
  });

  factory ProjectInventorySummaryDto.fromJson(Map<String, dynamic> json) {
    final idRaw = json['projectId'];
    if (idRaw is! num) {
      throw const FormatException('projectId is required');
    }
    final materialsRaw = json['materialsUsed'];
    final logsRaw = json['recentLogs'];

    return ProjectInventorySummaryDto(
      projectId: idRaw.toInt(),
      projectName: (json['projectName'] ?? '').toString(),
      materialsUsed: materialsRaw is List
          ? materialsRaw
              .map((e) =>
                  MaterialUsageItemDto.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : const [],
      recentLogs: logsRaw is List
          ? logsRaw
              .map((e) =>
                  InventoryLogDto.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : const [],
    );
  }
}

class ProjectService {
  final ApiClient _api;

  ProjectService(this._api);

  Future<List<ProjectDto>> getProjects() async {
    final res = await _api.get(ApiConfig.projects, auth: true);
    if (res is List) {
      return res
          .map((e) => ProjectDto.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const [];
  }

  Future<ProjectDto> createProject({
    required String name,
    required String location,
    String? deadline,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'location': location.trim(),
    };
    if (deadline != null && deadline.trim().isNotEmpty) {
      body['deadline'] = deadline.trim();
    }

    final res = await _api.post(
      ApiConfig.projects,
      body: body,
      auth: true,
    );
    return ProjectDto.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<ProjectDto> updateProject({
    required int id,
    int? progress,
    String? status,
    String? deadline,
    String? location,
  }) async {
    final body = <String, dynamic>{};
    if (progress != null) body['progress'] = progress;
    if (status != null) body['status'] = status;
    if (deadline != null) body['deadline'] = deadline;
    if (location != null) body['location'] = location;

    final res = await _api.patch(
      ApiConfig.projectById(id),
      body: body,
      auth: true,
    );
    return ProjectDto.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<ProjectInventorySummaryDto> getProjectInventory(int projectId) async {
    final res = await _api.get(
      ApiConfig.projectInventory(projectId),
      auth: true,
    );
    return ProjectInventorySummaryDto.fromJson(
      Map<String, dynamic>.from(res as Map),
    );
  }
}
