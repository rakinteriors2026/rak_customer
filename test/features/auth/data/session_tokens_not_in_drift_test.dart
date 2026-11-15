import 'package:flutter_test/flutter_test.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/storage/in_memory_session_storage.dart';
import 'package:rak_customer/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:rak_customer/features/auth/data/repositories/auth_repository_impl.dart';

import '../../../helpers/memory_database.dart';

/// F-03: real tokens live only in session storage. The Drift sessions table
/// may keep an opaque id, never the access or refresh token.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = createMemoryDatabase();
    await db.seedIfNeeded();
  });

  tearDown(() async {
    await db.close();
  });

  test('verifyOtp stores tokens in session storage, not in Drift', () async {
    final storage = InMemorySessionStorage();
    final auth = AuthRepositoryImpl(
      datasource: AuthLocalDatasource(
        db: db,
        clock: Clock(now: () => DateTime.utc(2026, 9, 8, 6, 30)),
      ),
      sessionStorage: storage,
    );

    final challenge = await auth.requestOtp(
      phone: '+919876540001',
      purpose: 'login',
    );
    final session = await auth.verifyOtp(
      challengeId: challenge.valueOrNull!.id,
      code: '123456',
    );

    final stored = await storage.readSession();
    expect(stored, isNotNull);
    expect(stored!.accessToken, session.valueOrNull!.accessToken);
    expect(stored.refreshToken, session.valueOrNull!.refreshToken);

    final rows = await db.customSelect('SELECT * FROM auth_sessions').get();
    expect(rows, isNotEmpty);
    for (final row in rows) {
      for (final value in row.data.values) {
        expect(value, isNot(stored.accessToken));
        expect(value, isNot(stored.refreshToken));
      }
    }
  });
}
