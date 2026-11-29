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
      );
    }
    if (statusCode == 400 || code == 'validation') {
      return ValidationFailure(
        message ?? 'Please check the details and try again.',
      );
    }
    if (statusCode == 404 || code == 'not_found') {
      return NotFoundFailure(message ?? 'This item is not available.');
    }
    if (statusCode == 409 || code == 'conflict') {
      return ConflictFailure(
        message ?? 'This action could not be completed.',
      );
    }
    if (statusCode == 429 || code == 'rate_limited') {
      return RateLimitedFailure(
        message ?? 'Please wait before trying again.',
      );
    }
    if (statusCode >= 500) {
      return ServiceUnavailableFailure(
        message ?? 'Server is temporarily unavailable. Please try again.',
      );
    }
    return UnknownFailure(
      message ?? 'Something went wrong. Please try again.',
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
