import 'dart:convert';

import 'package:http/http.dart' as http;

/// API base URL. Override at build/run time, e.g.
/// flutter run -d chrome --dart-define=SOAAS_API_BASE=https://localhost:8091
const String _configuredApiBase = String.fromEnvironment('SOAAS_API_BASE');

/// When the app is served by the API itself (port 8091), call the same origin;
/// otherwise fall back to the local development API.
String defaultApiBase() {
  if (_configuredApiBase.isNotEmpty) return _configuredApiBase;
  final page = Uri.base;
  if ((page.scheme == 'http' || page.scheme == 'https') && page.port == 8091) {
    return page.origin;
  }
  return 'http://127.0.0.1:8091';
}

class ApiException implements Exception {
  ApiException(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => 'HTTP $status: $message';
}

class UserInfo {
  UserInfo({
    required this.userId,
    required this.idNumber,
    required this.fullName,
    required this.role,
    this.orgId,
  });

  factory UserInfo.fromJson(Map<String, dynamic> json) => UserInfo(
        userId: json['user_id'] as int,
        idNumber: json['id_number'] as String,
        fullName: json['full_name'] as String,
        role: json['role'] as String,
        orgId: json['org_id'] as int?,
      );

  final int userId;
  final String idNumber;
  final String fullName;
  final String role;
  final int? orgId;

  bool get isAdmin => role == 'admin';
}

/// Thin JSON client. The bearer token is kept in memory only and is never
/// printed or written to browser storage.
class ApiClient {
  ApiClient({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? defaultApiBase(),
        _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  String? _token;
  UserInfo? user;

  bool get signedIn => _token != null;

  Map<String, String> _headers({bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<Map<String, dynamic>> get(String path) async {
    final response = await _client
        .get(Uri.parse('$baseUrl$path'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    return _decode(response);
  }

  Future<Map<String, dynamic>> post(String path,
      [Map<String, dynamic> body = const {}]) async {
    final response = await _client
        .post(Uri.parse('$baseUrl$path'),
            headers: _headers(json: true), body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      // Non-JSON body: keep the empty map and fall back to a generic message.
    }
    if (response.statusCode >= 400) {
      throw ApiException(
          response.statusCode, (data['error'] ?? 'Request failed').toString());
    }
    return data;
  }

  Future<UserInfo> login(String idNumber, String password) async {
    final data =
        await post('/login', {'id_number': idNumber, 'password': password});
    _token = data['token'] as String;
    user = UserInfo.fromJson(data['user'] as Map<String, dynamic>);
    return user!;
  }

  Future<void> logout() async {
    try {
      if (_token != null) await post('/logout');
    } finally {
      clearSession();
    }
  }

  void clearSession() {
    _token = null;
    user = null;
  }
}
