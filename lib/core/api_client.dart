import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'session_store.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.code});
  final String message;
  final int? statusCode;
  final String? code;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();
  static const baseUrl = String.fromEnvironment(
    'TTFL_API_URL',
    defaultValue: 'https://ttfl-store-backend-af5u.onrender.com',
  );
  final http.Client _client;
  Future<void>? _refreshing;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');
  Future<Map<String, dynamic>> get(String path, {bool auth = false}) =>
      _send('GET', path, auth: auth);
  Future<Map<String, dynamic>> post(String path, {Object? body, bool auth = false}) =>
      _send('POST', path, body: body, auth: auth);
  Future<Map<String, dynamic>> patch(String path, {Object? body, bool auth = false}) =>
      _send('PATCH', path, body: body, auth: auth);
  Future<Map<String, dynamic>> delete(String path, {bool auth = false}) =>
      _send('DELETE', path, auth: auth);

  Future<Map<String, dynamic>> _send(String method, String path,
      {Object? body, bool auth = false, bool retried = false}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    final token = await SessionStore.instance.accessToken;
    if (auth && token != null) headers['Authorization'] = 'Bearer $token';
    late http.Response response;
    try {
      final request = http.Request(method, _uri(path))..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client.send(request).timeout(const Duration(seconds: 35));
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException('The TTFL Store server took too long to respond. Please try again.');
    } on Exception {
      throw ApiException('Unable to reach TTFL Store. Check your internet connection and try again.');
    }

    final decoded = _decode(response.body);
    if (response.statusCode == 401 && auth && !retried &&
        !path.startsWith('/api/auth/mobile/')) {
      await _refreshSession();
      return _send(method, path, body: body, auth: auth, retried: true);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded['error'];
      final message = error is Map ? error['message'] : decoded['message'];
      final code = error is Map ? error['code'] : decoded['code'];
      throw ApiException(
        message is String ? message : 'The server returned an HTTP error.',
        statusCode: response.statusCode,
        code: code is String ? code : null,
      );
    }
    return decoded;
  }

  Map<String, dynamic> _decode(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    try {
      final value = jsonDecode(body);
      if (value is Map<String, dynamic>) return value;
      return <String, dynamic>{'data': value};
    } on FormatException {
      throw ApiException('The server returned an unreadable response.');
    }
  }

  Future<void> _refreshSession() async {
    _refreshing ??= () async {
      final refresh = await SessionStore.instance.refreshToken;
      if (refresh == null || refresh.isEmpty) {
        await SessionStore.instance.clear();
        throw ApiException('Your session has expired. Please sign in again.', statusCode: 401);
      }
      try {
        final result = await _send(
          'POST',
          '/api/auth/mobile/refresh',
          body: {'refreshToken': refresh},
          retried: true,
        );
        final access = result['accessToken'];
        final nextRefresh = result['refreshToken'];
        if (access is! String || nextRefresh is! String) {
          throw ApiException('The server returned an invalid session.');
        }
        await SessionStore.instance.save(accessToken: access, refreshToken: nextRefresh);
      } catch (_) {
        await SessionStore.instance.clear();
        rethrow;
      }
    }();
    try {
      await _refreshing;
    } finally {
      _refreshing = null;
    }
  }
}
