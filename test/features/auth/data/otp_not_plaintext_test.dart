import 'package:flutter_test/flutter_test.dart';
import 'package:rak_customer/core/config/local_demo_config.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/features/auth/data/datasources/auth_local_datasource.dart';

import '../../../helpers/memory_database.dart';

/// F-08: an OTP challenge row must never contain the plaintext code.
void main() {
  late AppDatabase db;
  final clock = Clock(now: () => DateTime.utc(2026, 9, 8, 6, 30));

  setUp(() async {
    db = createMemoryDatabase();
    await db.seedIfNeeded();
  });

  tearDown(() async {
    await db.close();
  });

  test('requestOtp does not persist the plaintext code, and it still verifies',
      () async {
    final datasource = AuthLocalDatasource(db: db, clock: clock, demoMode: true);
    final challenge = await datasource.requestOtp(
      phone: '+919876540001',
      purpose: 'login',
    );

    final rows = await db.customSelect('SELECT * FROM otp_challenges').get();
    expect(rows, isNotEmpty);
    for (final row in rows) {
      for (final value in row.data.values) {
        expect('$value', isNot(LocalDemoConfig.demoOtpCode));
      }
    }

    final account = await datasource.verifyOtp(
      challengeId: challenge.id,
      code: LocalDemoConfig.demoOtpCode,
    );
    expect(account.phone, '+919876540001');
  });
}
