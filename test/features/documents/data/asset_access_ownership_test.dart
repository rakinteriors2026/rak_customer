import 'package:flutter_test/flutter_test.dart';
import 'package:rak_customer/core/data/datasources/asset_access_local_datasource.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:rak_customer/core/data/db/seed.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/features/designs/data/datasources/designs_local_datasource.dart';
import 'package:rak_customer/features/designs/data/repositories/design_repository_impl.dart';
import 'package:rak_customer/features/documents/data/datasources/documents_local_datasource.dart';
import 'package:rak_customer/features/documents/data/repositories/document_repository_impl.dart';
import 'package:rak_customer/features/updates/data/datasources/updates_local_datasource.dart';
import 'package:rak_customer/features/updates/data/repositories/updates_repository_impl.dart';

import '../../../helpers/memory_database.dart';

/// F-02: access-by-asset-id must be scoped to the account that owns the
/// project the asset belongs to. A miss and a foreign asset look the same.
void main() {
  late AppDatabase db;
  late AssetAccessLocalDatasource access;
  late DocumentRepositoryImpl documents;
  late DesignRepositoryImpl designs;
  late UpdatesRepositoryImpl updates;

  const unavailable = 'This file is no longer available.';

  setUp(() async {
    db = createMemoryDatabase();
    await db.seedIfNeeded();
    access = AssetAccessLocalDatasource(
      db: db,
      clock: Clock(now: () => DateTime.utc(2026, 9, 8, 6, 30)),
    );
    documents = DocumentRepositoryImpl(
      DocumentsLocalDatasource(db: db, assetAccess: access),
    );
    designs = DesignRepositoryImpl(
      DesignsLocalDatasource(db: db, assetAccess: access),
    );
    updates = UpdatesRepositoryImpl(
      UpdatesLocalDatasource(db: db, assetAccess: access),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Rahul requesting Anjali\'s document gets NotFoundFailure', () async {
    final result = await documents.requestAccess(
      accountId: SeedData.buyerAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_doc_agreement',
    );
    expect(result.failureOrNull, isA<NotFoundFailure>());
    expect(result.failureOrNull?.message, unavailable);
    expect(result.valueOrNull, isNull);
  });

  test('the document owner receives a grant', () async {
    final result = await documents.requestAccess(
      accountId: SeedData.projectsAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_doc_agreement',
    );
    expect(result.isSuccess, isTrue);
    expect(result.valueOrNull?.assetId, 'ast_doc_agreement');
  });

  test('withdrawn and unpublished documents still fail for the owner', () async {
    final draft = await documents.requestAccess(
      accountId: SeedData.projectsAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_doc_draft',
    );
    expect(draft.failureOrNull, isA<NotFoundFailure>());
    expect(draft.failureOrNull?.message, unavailable);
  });

  test('Rahul requesting Anjali\'s design asset gets NotFoundFailure', () async {
    final result = await designs.requestAccess(
      accountId: SeedData.buyerAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_design_living',
    );
    expect(result.failureOrNull, isA<NotFoundFailure>());
    expect(result.failureOrNull?.message, unavailable);
  });

  test('the design owner receives a grant; an unknown id fails the same way',
      () async {
    final owned = await designs.requestAccess(
      accountId: SeedData.projectsAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_design_living',
    );
    expect(owned.isSuccess, isTrue);

    final missing = await designs.requestAccess(
      accountId: SeedData.projectsAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_does_not_exist',
    );
    expect(missing.failureOrNull, isA<NotFoundFailure>());
    expect(missing.failureOrNull?.message, unavailable);
  });

  test('Rahul requesting Anjali\'s site photo gets NotFoundFailure', () async {
    final result = await updates.requestAssetAccess(
      accountId: SeedData.buyerAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_joinery_1',
    );
    expect(result.failureOrNull, isA<NotFoundFailure>());
    expect(result.failureOrNull?.message, unavailable);
  });

  test('the site-photo owner receives a grant; withdrawn still fails', () async {
    final owned = await updates.requestAssetAccess(
      accountId: SeedData.projectsAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_joinery_1',
    );
    expect(owned.isSuccess, isTrue);

    final withdrawn = await updates.requestAssetAccess(
      accountId: SeedData.projectsAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_kitchen_withdrawn',
    );
    expect(withdrawn.failureOrNull, isA<NotFoundFailure>());
    expect(withdrawn.failureOrNull?.message, unavailable);

    final draft = await updates.requestAssetAccess(
      accountId: SeedData.projectsAccountId,
      projectId: SeedData.alBarariId,
      assetId: 'ast_draft_internal',
    );
    expect(draft.failureOrNull, isA<NotFoundFailure>());
    expect(draft.failureOrNull?.message, unavailable);
  });
}
