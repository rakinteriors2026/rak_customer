import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rak_customer/core/data/datasources/asset_access_local_datasource.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/domain/entities/account.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/repositories/auth_repository.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/features/auth/domain/usecases/get_current_session.dart';
import 'package:rak_customer/features/auth/domain/usecases/logout.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/favourites_cubit.dart';

import '../helpers/memory_database.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _anjali = Account(
  id: 'acc_projects',
  phone: '+919876540001',
  displayName: 'Anjali Menon',
  hasProjects: true,
);
const _rahul = Account(
  id: 'acc_buyer',
  phone: '+919876540002',
  displayName: 'Rahul Nair',
  hasProjects: false,
);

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

  Future<void> withdraw(String assetId) => (db.update(db.assets)
        ..where((t) => t.id.equals(assetId)))
      .write(const AssetsCompanion(withdrawn: Value(true)));

  test('teardown clears favourites and cached asset grants', () async {
    final teardown = SessionTeardown();
    final favourites = FavouritesCubit();
    final assetAccess = AssetAccessLocalDatasource(db: db, clock: clock);
    teardown.register(favourites);
    teardown.register(assetAccess);
    addTearDown(favourites.close);

    favourites.toggle('prod_oak_table');
    expect(favourites.state, contains('prod_oak_table'));

    final first = await assetAccess.requestAccess(
      accountId: 'acc_projects',
      projectId: 'prj_albarari',
      assetId: 'ast_doc_agreement',
    );
    expect(first.assetId, 'ast_doc_agreement');

    // Asset is withdrawn after the grant was cached...
    await withdraw('ast_doc_agreement');
    // ...the cache still serves it, proving the grant is in-memory state.
    final cached = await assetAccess.requestAccess(
      accountId: 'acc_projects',
      projectId: 'prj_albarari',
      assetId: 'ast_doc_agreement',
    );
    expect(cached.assetId, 'ast_doc_agreement');

    await teardown.clear();

    // Favourites are wiped.
    expect(favourites.state, isEmpty);
    // The cached grant is gone, so the now-withdrawn asset is not served.
    await expectLater(
      assetAccess.requestAccess(
        accountId: 'acc_projects',
        projectId: 'prj_albarari',
        assetId: 'ast_doc_agreement',
      ),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test(
    'sign in as Anjali, sign out, sign in as Rahul: no Anjali state remains',
    () async {
      final repo = _MockAuthRepository();
      when(() => repo.logout()).thenAnswer((_) async => const Success(null));

      final teardown = SessionTeardown();
      final favourites = FavouritesCubit();
      final assetAccess = AssetAccessLocalDatasource(db: db, clock: clock);
      teardown.register(favourites);
      teardown.register(assetAccess);
      addTearDown(favourites.close);

      final session = SessionCubit(
        getCurrentSession: GetCurrentSession(repo),
        logout: Logout(repo),
        teardown: teardown,
      );
      addTearDown(session.close);

      // Anjali signs in and builds up in-memory state.
      session.signedIn(_anjali);
      favourites.toggle('prod_oak_table');
      await assetAccess.requestAccess(
        accountId: 'acc_projects',
        projectId: 'prj_albarari',
        assetId: 'ast_doc_agreement',
      );
      await withdraw('ast_doc_agreement');

      // Sign out must tear everything down.
      await session.signOut();
      expect(favourites.state, isEmpty);
      await expectLater(
        assetAccess.requestAccess(
          accountId: 'acc_projects',
          projectId: 'prj_albarari',
          assetId: 'ast_doc_agreement',
        ),
        throwsA(isA<NotFoundFailure>()),
      );

      // Rahul signs in to a clean slate.
      session.signedIn(_rahul);
      expect(favourites.state, isEmpty);
    },
  );

  test('account switch without a restart clears the prior account state',
      () async {
    final repo = _MockAuthRepository();
    when(() => repo.logout()).thenAnswer((_) async => const Success(null));

    final teardown = SessionTeardown();
    final favourites = FavouritesCubit();
    teardown.register(favourites);
    addTearDown(favourites.close);

    final session = SessionCubit(
      getCurrentSession: GetCurrentSession(repo),
      logout: Logout(repo),
      teardown: teardown,
    );
    addTearDown(session.close);

    session.signedIn(_anjali);
    favourites.toggle('prod_oak_table');
    expect(favourites.state, contains('prod_oak_table'));

    // Switch straight to Rahul without an intervening sign-out.
    session.signedIn(_rahul);
    await Future<void>.delayed(Duration.zero);

    expect(favourites.state, isEmpty);
  });
}
