import '../constants/api_config.dart';
import 'api_client.dart';
import 'project_service.dart';

DateTime? _parseOptionalDateTime(dynamic value) {
  if (value == null) return null;
  final str = value.toString().trim();
  if (str.isEmpty) return null;
  return DateTime.tryParse(str);
}

class InventoryItemDto {
  final int id;
  final String name;
  final String sku;
  final String category;
  final double stock;
  final String unit;
  final double minBuffer;
  final String location;
  final int? createdBy;
  final DateTime? updatedAt;

  const InventoryItemDto({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.stock,
    required this.unit,
    required this.minBuffer,
    required this.location,
    this.createdBy,
    this.updatedAt,
  });

  bool get isLowStock => stock <= minBuffer;

  factory InventoryItemDto.fromJson(Map<String, dynamic> json) {
    return InventoryItemDto(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      stock: (json['stock'] as num).toDouble(),
      unit: (json['unit'] ?? '').toString(),
      minBuffer: (json['minBuffer'] as num?)?.toDouble() ?? 10.0,
      location: (json['location'] ?? '').toString(),
      createdBy: (json['createdBy'] as num?)?.toInt(),
      updatedAt: _parseOptionalDateTime(json['updatedAt']),
    );
  }
}

class DeductInventoryResponseDto {
  final InventoryItemDto item;
  final InventoryLogDto log;

  const DeductInventoryResponseDto({
    required this.item,
    required this.log,
  });

  factory DeductInventoryResponseDto.fromJson(Map<String, dynamic> json) {
    return DeductInventoryResponseDto(
      item: InventoryItemDto.fromJson(
        Map<String, dynamic>.from(json['item'] as Map),
      ),
      log: InventoryLogDto.fromJson(
        Map<String, dynamic>.from(json['log'] as Map),
      ),
    );
  }
}

class MaterialProjectUsageDto {
  final int projectId;
  final String projectName;
  final double totalQuantity;
  final String unit;

  const MaterialProjectUsageDto({
    required this.projectId,
    required this.projectName,
    required this.totalQuantity,
    required this.unit,
  });

  factory MaterialProjectUsageDto.fromJson(Map<String, dynamic> json) {
    return MaterialProjectUsageDto(
      projectId: (json['projectId'] as num).toInt(),
      projectName: (json['projectName'] ?? '').toString(),
      totalQuantity: (json['totalQuantity'] as num).toDouble(),
      unit: (json['unit'] ?? '').toString(),
    );
  }
}

class InventoryService {
  final ApiClient _client;

  InventoryService(this._client);

  Future<List<InventoryItemDto>> getInventory() async {
    final data = await _client.get(ApiConfig.inventory, auth: true);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => InventoryItemDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<InventoryItemDto> createItem({
    required String name,
    required String sku,
    required String category,
    required double stock,
    required String unit,
    double? minBuffer,
    required String location,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'sku': sku.trim().toUpperCase(),
      'category': category.trim(),
      'stock': stock,
      'unit': unit.trim(),
      'location': location.trim(),
    };
    if (minBuffer != null) {
      body['minBuffer'] = minBuffer;
    }

    final data = await _client.post(
      ApiConfig.inventory,
      body: body,
      auth: true,
    );
    return InventoryItemDto.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<DeductInventoryResponseDto> deductStock({
    required int id,
    required double quantity,
    int? projectId,
    required String purpose,
  }) async {
    final body = <String, dynamic>{
      'quantity': quantity,
      'purpose': purpose.trim(),
    };
    if (projectId != null) {
      body['projectId'] = projectId;
    }

    final data = await _client.post(
      ApiConfig.inventoryDeduct(id),
      body: body,
      auth: true,
    );
    return DeductInventoryResponseDto.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<List<InventoryLogDto>> getLogs({
    int? projectId,
    int? materialId,
  }) async {
    final queryParameters = <String, String>{};
    if (projectId != null) {
      queryParameters['projectId'] = projectId.toString();
    } else if (materialId != null) {
      queryParameters['materialId'] = materialId.toString();
    }

    final path = Uri(
      path: ApiConfig.inventoryLogs,
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    ).toString();

    final data = await _client.get(path, auth: true);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => InventoryLogDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<MaterialProjectUsageDto>> getMaterialProjectUsage(
    int materialId,
  ) async {
    final data = await _client.get(
      ApiConfig.inventoryProjects(materialId),
      auth: true,
    );
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (e) => MaterialProjectUsageDto.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }
}
