import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:rak_customer/core/config/api_config.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/network/api_error_parser.dart';
import 'package:rak_customer/core/storage/session_storage.dart';

enum ApiAuthMode { none, optional, required }

class ApiClient {
  ApiClient({
    required SessionStorage sessionStorage,
    String baseUrl = ApiConfig.baseUrl,
    HttpClient? httpClient,
    void Function()? onUnauthorized,
  }) : _sessionStorage = sessionStorage,
       _baseUrl = baseUrl,
       _httpClient = httpClient ?? _createHttpClient(),
       _onUnauthorized = onUnauthorized;

  final SessionStorage _sessionStorage;
  final String _baseUrl;
  final HttpClient _httpClient;
  void Function()? _onUnauthorized;
  Future<bool>? _refreshInFlight;

  void setOnUnauthorized(void Function()? callback) {
    _onUnauthorized = callback;
  }

  static HttpClient _createHttpClient() {
    final client = HttpClient();
    client.connectionTimeout = ApiConfig.connectTimeout;
    return client;
  }

  Future<dynamic> get(
    String key, {
    Map<String, String?> query = const {},
    ApiAuthMode auth = ApiAuthMode.required,
  }) {
    return _send(
      method: 'GET',
      key: key,
      query: query,
      auth: auth,
    );
  }

  Future<dynamic> post(
    String key, {
    Map<String, dynamic>? body,
    Map<String, String?> query = const {},
    ApiAuthMode auth = ApiAuthMode.required,
  }) {
    return _send(
      method: 'POST',
      key: key,
      query: query,
      body: body,
      auth: auth,
    );
  }

  Future<dynamic> put(
    String key, {
    Map<String, dynamic>? body,
    Map<String, String?> query = const {},
    ApiAuthMode auth = ApiAuthMode.required,
  }) {
    return _send(
      method: 'PUT',
      key: key,
      query: query,
      body: body,
      auth: auth,
    );
  }

  Future<dynamic> patch(
    String key, {
    Map<String, dynamic>? body,
    Map<String, String?> query = const {},
    ApiAuthMode auth = ApiAuthMode.required,
  }) {
    return _send(
      method: 'PATCH',
      key: key,
      query: query,
      body: body,
      auth: auth,
    );
  }

  Future<dynamic> delete(
    String key, {
    Map<String, String?> query = const {},
    ApiAuthMode auth = ApiAuthMode.required,
  }) {
    return _send(
      method: 'DELETE',
      key: key,
      query: query,
      auth: auth,
    );
  }

  Future<dynamic> _send({
    required String method,
    required String key,
    Map<String, String?> query = const {},
    Map<String, dynamic>? body,
    required ApiAuthMode auth,
    bool allowRefresh = true,
  }) async {
    final stored = auth == ApiAuthMode.none
        ? null
        : await _sessionStorage.readSession();
    if (auth == ApiAuthMode.required &&
        (stored == null || stored.accessToken.isEmpty)) {
      throw const UnauthorizedFailure();
    }

    final uri = _buildUri(key, query);
    final response = await _execute(
      method: method,
      uri: uri,
      token: stored?.accessToken,
      body: body == null && (method == 'POST' || method == 'PUT' || method == 'PATCH')
          ? {'key': key}
          : (body == null ? null : {'key': key, ...body}),
    );

    if (response.statusCode == 401 &&
        allowRefresh &&
        auth != ApiAuthMode.none &&
        key != 'auth-refresh' &&
        key != 'refresh-token' &&
        stored != null &&
        stored.accessToken.isNotEmpty) {
      final refreshed = await refreshSession();
      if (refreshed) {
        return _send(
          method: method,
          key: key,
          query: query,
          body: body,
          auth: auth,
          allowRefresh: false,
        );
      }
      _onUnauthorized?.call();
    }

    if (response.statusCode == 204) {
      return null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiErrorParser.fromResponse(response.statusCode, response.body);
    }

    if (response.body.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final status = decoded['status'];
        final result = decoded['result'];
        if (status == 'error' || status == 'fail' || result == 'fail') {
          final code = decoded['code'] is int ? decoded['code'] as int : 400;
          throw ApiErrorParser.fromResponse(code, response.body);
        }
      }
      return decoded;
    } on Failure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Invalid response from server.');
    }
  }

  /// Triggers a single-flight token refresh using the stored refresh token.
  /// Returns `true` if new rotated tokens were saved successfully.
  Future<bool> refreshSession() {
    final active = _refreshInFlight;
    if (active != null) return active;

    final future = _performRefresh();
    _refreshInFlight = future;
    return future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
  }

  Future<bool> _performRefresh() async {
    try {
      final stored = await _sessionStorage.readSession();
      if (stored == null || stored.refreshToken.isEmpty) return false;

      final uri = _buildUri('auth-refresh', const {});
      final response = await _execute(
        method: 'POST',
        uri: uri,
        body: {
          'key': 'auth-refresh',
          'refreshToken': stored.refreshToken,
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return false;
      final sessionMap = decoded['session'] as Map<String, dynamic>?;
      final newAccess = (decoded['accessToken'] ??
              decoded['token'] ??
              sessionMap?['accessToken'] ??
              sessionMap?['token'])
          as String?;
      final newRefresh = (decoded['refreshToken'] ??
              sessionMap?['refreshToken'] ??
              newAccess)
          as String?;
      if (newAccess == null ||
          newAccess.isEmpty ||
          newRefresh == null ||
          newRefresh.isEmpty) {
        return false;
      }

      await _sessionStorage.saveSession(
        StoredSession(
          accountId: stored.accountId,
          accessToken: newAccess,
          refreshToken: newRefresh,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Uri _buildUri(String key, Map<String, String?> query) {
    final base = Uri.parse(_baseUrl);
    final params = <String, String>{...base.queryParameters, 'key': key};
    for (final entry in query.entries) {
      final value = entry.value;
      if (value != null && value.isNotEmpty) {
        params[entry.key] = value;
      }
    }
    return base.replace(queryParameters: params);
  }

  Future<_RawResponse> _execute({
    required String method,
    required Uri uri,
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final stopwatch = Stopwatch()..start();
    final encodedBody = body == null ? null : jsonEncode(body);
    if (kDebugMode) {
      debugPrint('┌── [API REQ] $method $uri');
      if (token != null && token.isNotEmpty) {
        debugPrint('│   Auth: Bearer $token');
      }
      if (encodedBody != null) {
        debugPrint('│   Body: $encodedBody');
      }
    }
    try {
      final request = await _httpClient
          .openUrl(method, uri)
          .timeout(ApiConfig.connectTimeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (encodedBody != null) {
        request.headers.contentType = ContentType.json;
        request.write(encodedBody);
      }
      final response = await request.close().timeout(ApiConfig.requestTimeout);
      final responseBody = await response
          .transform(utf8.decoder)
          .join()
          .timeout(ApiConfig.requestTimeout);
      if (kDebugMode) {
        debugPrint(
          '└── [API RES] $method $uri -> ${response.statusCode} '
          '(${stopwatch.elapsedMilliseconds}ms)',
        );
        debugPrint(
          '    Body: ${responseBody.isEmpty ? '<empty>' : responseBody}',
        );
      }
      return _RawResponse(statusCode: response.statusCode, body: responseBody);
    } on SocketException catch (e) {
      if (kDebugMode) debugPrint('└── [API ERR] $method $uri -> SocketException: $e');
      throw const NetworkFailure();
    } on TimeoutException catch (e) {
      if (kDebugMode) debugPrint('└── [API ERR] $method $uri -> Timeout: $e');
      throw const NetworkFailure('Request timed out. Please try again.');
    } on HttpException catch (e) {
      if (kDebugMode) debugPrint('└── [API ERR] $method $uri -> HttpException: $e');
      throw const NetworkFailure();
    } on HandshakeException catch (e) {
      if (kDebugMode) debugPrint('└── [API ERR] $method $uri -> HandshakeException: $e');
      throw const NetworkFailure('Secure connection failed.');
    }
  }
}

class _RawResponse {
  const _RawResponse({required this.statusCode, required this.body});
  final int statusCode;
  final String body;
}
