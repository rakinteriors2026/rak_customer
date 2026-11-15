import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Salted SHA-256 for OTP codes. The plaintext code is never written to the
/// database. A real OTP service must verify codes on the server and should
/// not persist them at all (F-08).
class OtpCodeHash {
  static String salt([Random? random]) {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  static String hash(String salt, String code) {
    return sha256.convert(utf8.encode('$salt:$code')).toString();
  }

  static bool matches({
    required String salt,
    required String codeHash,
    required String code,
  }) => codeHash == hash(salt, code);
}
