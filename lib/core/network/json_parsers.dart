import 'package:rak_customer/core/domain/entities/money.dart';

class JsonParsers {
  const JsonParsers._();

  static String str(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    if (value is String) return value;
    return value.toString();
  }

  static String? nullableStr(dynamic value) {
    if (value == null) return null;
    final text = value is String ? value : value.toString();
    return text.isEmpty ? null : text;
  }

  static int? nullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final trimmed = value.trim();
      return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt();
    }
    return null;
  }

  static int intVal(dynamic value, [int fallback = 0]) =>
      nullableInt(value) ?? fallback;

  static bool boolVal(dynamic value, [bool fallback = false]) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }

  static DateTime? nullableDateTime(dynamic value) {
    final text = nullableStr(value);
    if (text == null) return null;
    return DateTime.tryParse(text.replaceFirst(' ', 'T'));
  }

  static DateTime dateTime(dynamic value, {DateTime? fallback}) =>
      nullableDateTime(value) ?? fallback ?? DateTime.now().toUtc();

  static List<Map<String, dynamic>> mapList(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  static List<String> stringList(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((e) => nullableStr(e))
        .whereType<String>()
        .toList(growable: false);
  }

  static Money money(dynamic value, {String defaultCurrency = 'INR'}) {
    if (value is Map<String, dynamic>) {
      return Money(
        minorUnits: intVal(value['minorUnits']),
        currency: str(value['currency'], defaultCurrency),
      );
    }
    return Money(minorUnits: 0, currency: defaultCurrency);
  }
}
