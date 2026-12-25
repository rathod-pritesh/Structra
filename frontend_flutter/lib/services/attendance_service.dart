import '../constants/api_config.dart';
import 'api_client.dart';

class AttendanceRecordDto {
  final int id;
  final String employeeName;
  final String employeeEmail;
  final String date;
  final String checkInTime;
  final String? checkOutTime;
  final String status;

  const AttendanceRecordDto({
    required this.id,
    required this.employeeName,
    required this.employeeEmail,
    required this.date,
    required this.checkInTime,
    this.checkOutTime,
    required this.status,
  });

  bool get isCheckedOut =>
      checkOutTime != null && checkOutTime!.trim().isNotEmpty;

  String? get localDurationText {
    if (!isCheckedOut) return null;
    final inSecs = _parseTimeSeconds(checkInTime);
    final outSecs = _parseTimeSeconds(checkOutTime!);
    if (inSecs == null || outSecs == null || outSecs < inSecs) return null;
    final diff = outSecs - inSecs;
    final hours = diff ~/ 3600;
    final mins = (diff % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${mins}m';
    return '${mins}m';
  }

  static int? _parseTimeSeconds(String value) {
    final parts = value.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final s = parts.length >= 3
        ? int.tryParse(parts[2].split('.').first) ?? 0
        : 0;
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 3600 + m * 60 + s;
  }

  factory AttendanceRecordDto.fromJson(Map<String, dynamic> json) {
    final rawCheckOut = json['checkOutTime'];
    final checkOutStr = rawCheckOut?.toString().trim();
    return AttendanceRecordDto(
      id: (json['id'] as num).toInt(),
      employeeName: (json['employeeName'] ?? '').toString(),
      employeeEmail: (json['employeeEmail'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      checkInTime: (json['checkInTime'] ?? '').toString(),
      checkOutTime:
          (checkOutStr == null || checkOutStr.isEmpty) ? null : checkOutStr,
      status: (json['status'] ?? 'PRESENT').toString(),
    );
  }
}

class AttendanceService {
  final ApiClient _client;

  AttendanceService(this._client);

  Future<AttendanceRecordDto> checkIn() async {
    final data = await _client.post(
      ApiConfig.attendanceCheckIn,
      auth: true,
    );
    return AttendanceRecordDto.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<AttendanceRecordDto> checkOut() async {
    final data = await _client.patch(
      ApiConfig.attendanceCheckOut,
      auth: true,
    );
    return AttendanceRecordDto.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<List<AttendanceRecordDto>> getMyAttendance() async {
    final data = await _client.get(ApiConfig.attendanceMy, auth: true);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => AttendanceRecordDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<AttendanceRecordDto>> getAllAttendance() async {
    final data = await _client.get(ApiConfig.attendanceAll, auth: true);
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => AttendanceRecordDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
