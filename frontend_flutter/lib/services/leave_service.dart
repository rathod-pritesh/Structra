import '../constants/api_config.dart';
import 'api_client.dart';

String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String formatReadableDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final d = date.day.toString().padLeft(2, '0');
  final m = months[date.month - 1];
  return '$d $m ${date.year}';
}

DateTime _parseDateOnly(dynamic value) {
  final raw = (value ?? '').toString().trim();
  final parsed = DateTime.tryParse(raw);
  if (parsed != null) {
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
  return DateTime.now();
}

DateTime? _parseOptionalDateTime(dynamic value) {
  if (value == null) return null;
  final raw = value.toString().trim();
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

class LeaveRequestDto {
  final int id;
  final String employeeName;
  final String employeeEmail;
  final String leaveType;
  final DateTime fromDate;
  final DateTime toDate;
  final String reason;
  final String status;
  final DateTime appliedAt;
  final int? reviewedBy;
  final DateTime? reviewedAt;

  const LeaveRequestDto({
    required this.id,
    required this.employeeName,
    required this.employeeEmail,
    required this.leaveType,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.status,
    required this.appliedAt,
    this.reviewedBy,
    this.reviewedAt,
  });

  bool get isPending => status == 'PENDING';
  bool get isApproved => status == 'APPROVED';
  bool get isRejected => status == 'REJECTED';

  factory LeaveRequestDto.fromJson(Map<String, dynamic> json) {
    return LeaveRequestDto(
      id: (json['id'] as num).toInt(),
      employeeName: (json['employeeName'] ?? '').toString(),
      employeeEmail: (json['employeeEmail'] ?? '').toString(),
      leaveType: (json['leaveType'] ?? '').toString(),
      fromDate: _parseDateOnly(json['fromDate']),
      toDate: _parseDateOnly(json['toDate']),
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      appliedAt: _parseOptionalDateTime(json['appliedAt']) ?? DateTime.now(),
      reviewedBy: (json['reviewedBy'] as num?)?.toInt(),
      reviewedAt: _parseOptionalDateTime(json['reviewedAt']),
    );
  }
}

class LeaveService {
  final ApiClient _client;

  LeaveService(this._client);

  Future<LeaveRequestDto> applyLeave({
    required String leaveType,
    required DateTime fromDate,
    required DateTime toDate,
    required String reason,
  }) async {
    final data = await _client.post(
      ApiConfig.leaves,
      body: {
        'leaveType': leaveType.trim(),
        'fromDate': formatIsoDate(fromDate),
        'toDate': formatIsoDate(toDate),
        'reason': reason.trim(),
      },
      auth: true,
    );
    return LeaveRequestDto.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<LeaveRequestDto>> getMyLeaves() async {
    final data = await _client.get(ApiConfig.leavesMy, auth: true);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => LeaveRequestDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<LeaveRequestDto>> getAllLeaves({String? status}) async {
    final cleanStatus = status?.trim();
    final path = Uri(
      path: ApiConfig.leaves,
      queryParameters: (cleanStatus == null || cleanStatus.isEmpty)
          ? null
          : {'status': cleanStatus},
    ).toString();

    final data = await _client.get(path, auth: true);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => LeaveRequestDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<LeaveRequestDto> approveLeave(int id) async {
    final data = await _client.patch(
      ApiConfig.leaveApprove(id),
      auth: true,
    );
    return LeaveRequestDto.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LeaveRequestDto> rejectLeave(int id) async {
    final data = await _client.patch(
      ApiConfig.leaveReject(id),
      auth: true,
    );
    return LeaveRequestDto.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
