import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../constants/api_config.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String? code;
  final String message;

  const ApiException({
    this.statusCode,
    this.code,
    required this.message,
  });

  @override
  String toString() => message;
}

class ApiClient {
  final http.Client _client;
  final Future<String?> Function()? tokenProvider;
  final Future<void> Function()? onUnauthorized;

  ApiClient({
    http.Client? client,
    this.tokenProvider,
    this.onUnauthorized,
  }) : _client = client ?? http.Client();

  Uri _buildUri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, String>> _headers({bool auth = false}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth && tokenProvider != null) {
      final token = await tokenProvider!();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<dynamic> get(String path, {bool auth = true}) async {
    return _send(
      () async => _client
          .get(_buildUri(path), headers: await _headers(auth: auth))
          .timeout(ApiConfig.requestTimeout),
      isProtectedRequest: auth,
    );
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    return _send(
      () async => _client
          .post(
            _buildUri(path),
            headers: await _headers(auth: auth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConfig.requestTimeout),
      isProtectedRequest: auth,
    );
  }

  Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    return _send(
      () async => _client
          .patch(
            _buildUri(path),
            headers: await _headers(auth: auth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConfig.requestTimeout),
      isProtectedRequest: auth,
    );
  }

  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required String fileName,
    Uint8List? fileBytes,
    String? filePath,
    bool auth = true,
  }) async {
    return _send(
      () async {
        final request = http.MultipartRequest('POST', _buildUri(path));
        request.headers['Accept'] = 'application/json';
        if (auth && tokenProvider != null) {
          final token = await tokenProvider!();
          if (token != null && token.isNotEmpty) {
            request.headers['Authorization'] = 'Bearer $token';
          }
        }
        request.fields.addAll(fields);
        if (fileBytes != null) {
          request.files.add(
            http.MultipartFile.fromBytes(
              fileField,
              fileBytes,
              filename: fileName,
            ),
          );
        } else if (filePath != null && filePath.isNotEmpty) {
          request.files.add(
            await http.MultipartFile.fromPath(
              fileField,
              filePath,
              filename: fileName,
            ),
          );
        } else {
          throw const ApiException(message: 'Please select a file to upload.');
        }

        final streamed =
            await _client.send(request).timeout(ApiConfig.requestTimeout);
        return http.Response.fromStream(streamed);
      },
      isProtectedRequest: auth,
    );
  }

  Future<Uint8List> getBytes(String path, {bool auth = true}) async {
    try {
      final headers = <String, String>{};
      if (auth && tokenProvider != null) {
        final token = await tokenProvider!();
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        }
      }
      final response = await _client
          .get(_buildUri(path), headers: headers)
          .timeout(ApiConfig.requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.bodyBytes;
      }
      await _handleResponse(response, isProtectedRequest: auth);
      throw const ApiException(message: 'Failed to download file.');
    } on TimeoutException {
      throw const ApiException(
        message: 'Connection timed out. Please check that the server is running.',
      );
    } on SocketException {
      throw const ApiException(
        message: 'Unable to reach the server. Check your network connection.',
      );
    } on http.ClientException {
      throw const ApiException(
        message: 'Network request failed. Please try again.',
      );
    }
  }

  Future<dynamic> _send(
    Future<http.Response> Function() requestFn, {
    required bool isProtectedRequest,
  }) async {
    try {
      final response = await requestFn();
      return await _handleResponse(
        response,
        isProtectedRequest: isProtectedRequest,
      );
    } on TimeoutException {
      throw const ApiException(
        message: 'Connection timed out. Please check that the server is running.',
      );
    } on SocketException {
      throw const ApiException(
        message: 'Unable to reach the server. Check your network connection.',
      );
    } on http.ClientException {
      throw const ApiException(
        message: 'Network request failed. Please try again.',
      );
    } on FormatException {
      throw const ApiException(
        message: 'Unexpected response from server.',
      );
    }
  }

  Future<dynamic> _handleResponse(
    http.Response response, {
    required bool isProtectedRequest,
  }) async {
    final status = response.statusCode;
    dynamic decoded;

    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }
    }

    if (status >= 200 && status < 300) {
      return decoded;
    }

    if (status == 401 && isProtectedRequest && onUnauthorized != null) {
      await onUnauthorized!();
    }

    String? code;
    String? backendMessage;

    if (decoded is Map<String, dynamic>) {
      code = decoded['code']?.toString();
      backendMessage = decoded['message']?.toString();

      if ((backendMessage == null || backendMessage.isEmpty) &&
          decoded['errors'] is Map) {
        final errorsMap = decoded['errors'] as Map;
        if (errorsMap.isNotEmpty) {
          backendMessage = errorsMap.values.first.toString();
        }
      }
    }

    throw ApiException(
      statusCode: status,
      code: code,
      message: _friendlyErrorMessage(status, code, backendMessage),
    );
  }

  String _friendlyErrorMessage(int status, String? code, String? backendMsg) {
    if (status == 403 && code != null) {
      switch (code) {
        case 'PENDING_ROLE_ASSIGNMENT':
          return backendMsg ??
              'Your account is pending role assignment by Admin.';
        case 'PENDING_APPROVAL':
          return backendMsg ??
              'Your account is pending approval. Please wait for activation.';
        case 'DECLINED':
          return backendMsg ??
              'Your registration request was declined by Admin.';
      }
    }

    if (status == 400) {
      return backendMsg?.isNotEmpty == true
          ? backendMsg!
          : 'Invalid request. Please check your input.';
    }
    if (status == 401) {
      return backendMsg?.isNotEmpty == true
          ? backendMsg!
          : 'Invalid credentials or expired session.';
    }
    if (status == 403) {
      return backendMsg?.isNotEmpty == true
          ? backendMsg!
          : 'You do not have permission to perform this action.';
    }
    if (status == 404) {
      return backendMsg?.isNotEmpty == true
          ? backendMsg!
          : 'Requested resource was not found.';
    }
    if (status == 409) {
      return backendMsg?.isNotEmpty == true
          ? backendMsg!
          : 'This email is already registered.';
    }
    if (status == 429) {
      return backendMsg?.isNotEmpty == true
          ? backendMsg!
          : 'Too many attempts. Please request a new OTP.';
    }
    if (backendMsg != null && backendMsg.isNotEmpty) {
      return backendMsg;
    }
    if (status >= 500) {
      return 'Server error ($status). Please try again later.';
    }
    return 'Request failed ($status). Please check your input.';
  }
}
