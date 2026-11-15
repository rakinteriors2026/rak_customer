import 'package:drift/drift.dart';
import 'package:rak_customer/core/data/datasources/asset_access_local_datasource.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:rak_customer/core/domain/entities/page_result.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/features/updates/domain/entities/asset_access.dart';
import 'package:rak_customer/features/updates/domain/entities/site_update.dart';

class UpdatesLocalDatasource {
  UpdatesLocalDatasource({
    required AppDatabase db,
    required AssetAccessLocalDatasource assetAccess,
  }) : _db = db,
       _assetAccess = assetAccess;

  final AppDatabase _db;
  final AssetAccessLocalDatasource _assetAccess;

  void dropCachedAccess({
    required String accountId,
    required String assetId,
  }) => _assetAccess.dropCachedAccess(accountId: accountId, assetId: assetId);

  Future<PageResult<SiteUpdate>> listPublished({
    required String accountId,
    required String projectId,
    String? cursor,
    int pageSize = 20,
  }) async {
    final owned =
        await (_db.select(_db.projects)..where(
              (t) => t.id.equals(projectId) & t.accountId.equals(accountId),
            ))
            .getSingleOrNull();
    if (owned == null) {
      throw const NotFoundFailure('This project is not available.');
    }

    final query = _db.select(_db.siteUpdates)
      ..where((t) => t.projectId.equals(projectId) & t.published.equals(true))
      ..orderBy([(t) => OrderingTerm.desc(t.sortCursor)])
      ..limit(pageSize);
    if (cursor != null) {
      query.where((t) => t.sortCursor.isSmallerThanValue(cursor));
    }

    final rows = await query.get();
    final items = <SiteUpdate>[];
    for (final row in rows) {
      final links =
          await (_db.select(_db.siteUpdateAssets)
                ..where((t) => t.updateId.equals(row.id))
                ..orderBy([(t) => OrderingTerm.asc(t.sortIndex)]))
              .get();
      items.add(
        SiteUpdate(
          id: row.id,
          projectId: row.projectId,
          published: row.published,
          note: row.note,
          eventAt: row.eventAt,
          sortCursor: row.sortCursor,
          assets: links
              .map(
                (link) => SiteUpdateAssetRef(
                  assetId: link.assetId,
                  sortIndex: link.sortIndex,
                ),
              )
              .toList(),
        ),
      );
    }

    return PageResult(
      items: items,
      nextCursor: items.length == pageSize ? items.last.sortCursor : null,
    );
  }

  Future<AssetAccess> requestAccess({
    required String accountId,
    required String assetId,
    required String projectId,
  }) {
    // Ownership, published/withdrawn and the demo signed URL all live in the
    // shared access datasource so documents, designs and site photos share
    // one rule. (F-02)
    return _assetAccess.requestAccess(
      accountId: accountId,
      assetId: assetId,
      projectId: projectId,
    );
  }
}
