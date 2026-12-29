import 'dart:convert';

import 'package:rak_customer/core/domain/failures/failure.dart';

class ApiErrorParser {
  const ApiErrorParser._();

  static Failure fromResponse(int statusCode, String body) {
    final parsed = _tryDecode(body);
    final message = _extractMessage(parsed, statusCode);
    final code = _extractCode(parsed);

    if (statusCode == 401 || code == 'unauthorized') {
      return UnauthorizedFailure(
        message ?? 'Session expired. Please sign in again.',
        code ?? 'unauthorized',
      );
    }
    if (statusCode == 403 || code == 'login_disabled') {
      return ForbiddenFailure(
        message ?? 'Sign-in is disabled for this account.',
        code ?? 'login_disabled',
      );
    }
    if (statusCode == 400 || code == 'validation') {
      return ValidationFailure(
        message ?? 'Please check the details and try again.',
        code ?? 'validation',
      );
    }
    if (statusCode == 404 || code == 'not_found') {
      return NotFoundFailure(
        message ?? 'This item is not available.',
        code ?? 'not_found',
      );
    }
    if (statusCode == 409 || code == 'conflict') {
      return ConflictFailure(
        message ?? 'This action could not be completed.',
        code ?? 'conflict',
      );
    }
    if (statusCode == 429 || code == 'rate_limited') {
      return RateLimitedFailure(
        message ?? 'Please wait before trying again.',
        code ?? 'rate_limited',
      );
    }
    if (statusCode >= 500 || code == 'payment_unavailable') {
      return ServiceUnavailableFailure(
        message ?? 'Server is temporarily unavailable. Please try again.',
        code,
      );
    }
    return UnknownFailure(
      message ?? 'Something went wrong. Please try again.',
      code,
    );
  }

  static Map<String, dynamic>? _tryDecode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  static String? _extractMessage(Map<String, dynamic>? json, int statusCode) {
    if (json == null) return null;
    final error = json['error'];
    if (error is Map<String, dynamic>) {
      final msg = error['message'];
      if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    }
    final msg = json['message'];
    if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    return null;
  }

  static String? _extractCode(Map<String, dynamic>? json) {
    if (json == null) return null;
    final error = json['error'];
    if (error is Map<String, dynamic>) {
      final code = error['code'];
      if (code is String && code.trim().isNotEmpty) return code.trim();
    }
    return null;
  }
}
