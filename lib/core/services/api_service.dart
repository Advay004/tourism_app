import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../app/routes.dart';
import '../auth/session_manager.dart';
import '../config/api_config.dart';
import 'storage_service.dart';

/// Thrown for every failed API call. [message] is safe to show to the user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Thin JSON client for the Cherai Tourism Connect backend.
///
/// The base URL is supplied with `--dart-define=API_BASE_URL=...`.
/// Every method returns a decoded JSON object and throws [ApiException] on
/// network, decoding or non-2xx responses.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> get(String path, {String? token}) {
    return _send('GET', path, token: token);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send('POST', path, body: body, token: token);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send('PATCH', path, body: body, token: token);
  }

  Future<Map<String, dynamic>> delete(String path, {String? token}) {
    return _send('DELETE', path, token: token);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    if (!ApiConfig.isConfigured) {
      throw const ApiException(
        'No backend configured. Start the app with '
        '--dart-define=API_BASE_URL=<your API URL>.',
      );
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    http.Response response;
    try {
      final uri = _uri(path);
      final payload = body == null ? null : jsonEncode(body);

      if (method == 'GET') {
        response = await _client
            .get(uri, headers: headers)
            .timeout(ApiConfig.timeout);
      } else if (method == 'POST') {
        response = await _client
            .post(uri, headers: headers, body: payload)
            .timeout(ApiConfig.timeout);
      } else if (method == 'PATCH') {
        response = await _client
            .patch(uri, headers: headers, body: payload)
            .timeout(ApiConfig.timeout);
      } else if (method == 'DELETE') {
        response = await _client
            .delete(uri, headers: headers)
            .timeout(ApiConfig.timeout);
      } else {
        throw ApiException('Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on http.ClientException catch (error) {
      throw ApiException('Could not reach the server. ${error.message}');
    } catch (error) {
      throw ApiException('Network error: $error');
    }

    final decoded = _decode(response);

    if (response.statusCode == 401 && token != null && token.isNotEmpty) {
      await StorageService.clearAuthToken();
      await StorageService.clearUser();
      SessionManager.instance.clear();
      appRouter.go('/login');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    }

    return decoded;
  }

  Uri _uri(String path) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$normalized');
  }

  Map<String, dynamic> _decode(http.Response response) {
    final raw = response.body.trim();
    if (raw.isEmpty) return <String, dynamic>{};

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return <String, dynamic>{'data': decoded};
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response.',
        statusCode: response.statusCode,
      );
    }
  }

  String _errorMessage(Map<String, dynamic> decoded, int statusCode) {
    for (final key in const ['message', 'error', 'detail']) {
      final value = decoded[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return 'Request failed (HTTP $statusCode).';
  }

  void dispose() => _client.close();
}
