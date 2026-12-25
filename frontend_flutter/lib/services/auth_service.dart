import '../constants/api_config.dart';
import 'api_client.dart';

class AuthUserDto {
  final int id;
  final String name;
  final String email;
  final String? role;

  const AuthUserDto({
    required this.id,
    required this.name,
    required this.email,
    this.role,
  });

  factory AuthUserDto.fromJson(Map<String, dynamic> json) {
    return AuthUserDto(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: json['role']?.toString(),
    );
  }
}

class AuthSessionResponse {
  final String accessToken;
  final String tokenType;
  final AuthUserDto user;

  const AuthSessionResponse({
    required this.accessToken,
    required this.tokenType,
    required this.user,
  });

  factory AuthSessionResponse.fromJson(Map<String, dynamic> json) {
    return AuthSessionResponse(
      accessToken: (json['accessToken'] ?? '').toString(),
      tokenType: (json['tokenType'] ?? 'Bearer').toString(),
      user: AuthUserDto.fromJson(
        Map<String, dynamic>.from(json['user'] as Map),
      ),
    );
  }
}

class GoogleAuthOutcome {
  final bool created;
  final AuthSessionResponse? session;
  final AuthUserDto? createdUser;

  const GoogleAuthOutcome({
    required this.created,
    this.session,
    this.createdUser,
  });
}

class PendingRegistrationDto {
  final int id;
  final String name;
  final String email;
  final String createdAt;

  const PendingRegistrationDto({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
  });

  factory PendingRegistrationDto.fromJson(Map<String, dynamic> json) {
    return PendingRegistrationDto(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class AuthService {
  final ApiClient _api;

  AuthService(this._api);

  Future<String> sendRegisterOtp(String email) async {
    final res = await _api.post(
      ApiConfig.registerSendOtp,
      body: {'email': email.trim()},
    );
    if (res is Map<String, dynamic> && res['message'] != null) {
      return res['message'].toString();
    }
    return 'OTP sent to your email.';
  }

  Future<String> verifyRegisterOtp({
    required String email,
    required String otp,
  }) async {
    final res = await _api.post(
      ApiConfig.registerVerifyOtp,
      body: {
        'email': email.trim(),
        'otp': otp.trim(),
      },
    );
    if (res is Map<String, dynamic> && res['verificationToken'] != null) {
      return res['verificationToken'].toString();
    }
    throw const ApiException(message: 'Verification token missing in response.');
  }

  Future<AuthUserDto> completeRegistration({
    required String name,
    required String email,
    required String password,
    required String verificationToken,
  }) async {
    final res = await _api.post(
      ApiConfig.register,
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'verificationToken': verificationToken,
      },
    );
    return AuthUserDto.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<AuthSessionResponse> login({
    required String email,
    required String password,
  }) async {
    final res = await _api.post(
      ApiConfig.login,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );
    return AuthSessionResponse.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<GoogleAuthOutcome> googleAuth(String idToken) async {
    final res = await _api.post(
      ApiConfig.googleAuth,
      body: {'idToken': idToken},
    );
    final map = Map<String, dynamic>.from(res as Map);
    final token = map['accessToken']?.toString();
    if (token != null && token.isNotEmpty) {
      return GoogleAuthOutcome(
        created: false,
        session: AuthSessionResponse.fromJson(map),
      );
    }
    return GoogleAuthOutcome(
      created: true,
      createdUser: AuthUserDto.fromJson(map),
    );
  }

  Future<String> forgotPassword(String email) async {
    final res = await _api.post(
      ApiConfig.forgotPassword,
      body: {'email': email.trim()},
    );
    if (res is Map<String, dynamic> && res['message'] != null) {
      return res['message'].toString();
    }
    return 'Password reset OTP sent to email.';
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final res = await _api.post(
      ApiConfig.resetPassword,
      body: {
        'email': email.trim(),
        'otp': otp.trim(),
        'newPassword': newPassword,
      },
    );
    if (res is Map<String, dynamic> && res['message'] != null) {
      return res['message'].toString();
    }
    return 'Password reset successfully.';
  }

  Future<AuthUserDto> getCurrentUser() async {
    final res = await _api.get(ApiConfig.me, auth: true);
    return AuthUserDto.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<List<PendingRegistrationDto>> getRoleAssignmentQueue() async {
    final res = await _api.get(ApiConfig.roleAssignmentQueue, auth: true);
    if (res is List) {
      return res
          .map((e) => PendingRegistrationDto.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  Future<String> assignRole({
    required int userId,
    String? role,
    required bool approve,
  }) async {
    final body = <String, dynamic>{'approve': approve};
    if (approve && role != null) {
      body['role'] = role;
    }
    final res = await _api.patch(
      ApiConfig.assignRole(userId),
      body: body,
      auth: true,
    );
    if (res is Map<String, dynamic> && res['message'] != null) {
      return res['message'].toString();
    }
    return approve ? 'User approved.' : 'User declined.';
  }
}
