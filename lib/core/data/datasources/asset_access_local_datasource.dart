import 'package:drift/drift.dart';
import 'package:rak_customer/core/config/local_demo_config.dart';
import 'package:rak_customer/core/data/db/app_database.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/domain/entities/asset_access.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';

class AssetAccessLocalDatasource implements SessionScoped {
  AssetAccessLocalDatasource({
    required AppDatabase db,
    required Clock clock,
    Duration? accessTtl,
  }) : _db = db,
       _clock = clock,
       _accessTtl = accessTtl ?? LocalDemoConfig.assetAccessTtl;

  static const unavailable = NotFoundFailure(
    'This file is no longer available.',
  );

  final AppDatabase _db;
  final Clock _clock;
  final Duration _accessTtl;
  final Map<String, AssetAccess> _sessionAccess = {};

  void dropCachedAccess({
    required String accountId,
    required String assetId,
  }) => _sessionAccess.remove(_cacheKey(accountId, assetId));

  // F-07: in-memory grants must not survive sign-out / account switch.
  @override
  void clearSession() => _sessionAccess.clear();

  /// Issues a short-lived grant only when [assetId] belongs to a project owned
  /// by [accountId]. Not owned, missing, unpublished and withdrawn all return
  /// the same [NotFoundFailure] so a guess cannot tell those cases apart. (F-02)
  Future<AssetAccess> requestAccess({
    required String accountId,
    required String assetId,
    required String projectId,
  }) async {
    final now = _clock.now().toUtc();
    final cacheKey = _cacheKey(accountId, assetId);
    if (!await _ownsAsset(
      accountId: accountId,
      assetId: assetId,
      projectId: projectId,
    )) {
      _sessionAccess.remove(cacheKey);
      throw unavailable;
    }

    final cached = _sessionAccess[cacheKey];
    if (cached != null && !cached.isExpiredAt(now)) {
      return cached;
    }
    _sessionAccess.remove(cacheKey);

    final row = await (_db.select(
      _db.assets,
    )..where((t) => t.id.equals(assetId))).getSingleOrNull();
    if (row == null || !row.published || row.withdrawn) {
      throw unavailable;
    }

    final access = AssetAccess(
      assetId: row.id,
      // Demo-only stand-in. The real API implementation must return a
      // server-signed URL scoped to the caller, and must never mint one here.
      signedUrl: _demoSignedUrl(row.id, now),
      expiresAt: now.add(_accessTtl),
      visualHint: row.visualHint,
      caption: row.caption,
    );
    _sessionAccess[cacheKey] = access;
    return access;
  }

  String _cacheKey(String accountId, String assetId) => '$accountId|$assetId';

  /// Local demo URL. Isolated so the API-backed datasource can replace it
  /// without touching the ownership check.
  String _demoSignedUrl(String assetId, DateTime now) =>
      'local-asset://$assetId?t=${now.microsecondsSinceEpoch}';

  Future<bool> _ownsAsset({
    required String accountId,
    required String assetId,
    required String projectId,
  }) async {
    final document =
        await (_db.select(_db.projectDocuments).join([
              innerJoin(
                _db.projects,
                _db.projects.id.equalsExp(_db.projectDocuments.projectId),
              ),
            ])..where(
              _db.projectDocuments.assetId.equals(assetId) &
                  _db.projectDocuments.projectId.equals(projectId) &
                  _db.projects.accountId.equals(accountId),
            ))
            .get();
    if (document.isNotEmpty) return true;

    final design =
        await (_db.select(_db.designAssets).join([
              innerJoin(
                _db.designs,
                _db.designs.id.equalsExp(_db.designAssets.designId),
              ),
              innerJoin(
                _db.projects,
                _db.projects.id.equalsExp(_db.designs.projectId),
              ),
            ])..where(
              _db.designAssets.assetId.equals(assetId) &
                  _db.designs.projectId.equals(projectId) &
                  _db.projects.accountId.equals(accountId),
            ))
            .get();
    if (design.isNotEmpty) return true;

    final photo =
        await (_db.select(_db.siteUpdateAssets).join([
              innerJoin(
                _db.siteUpdates,
                _db.siteUpdates.id.equalsExp(_db.siteUpdateAssets.updateId),
              ),
              innerJoin(
                _db.projects,
                _db.projects.id.equalsExp(_db.siteUpdates.projectId),
              ),
            ])..where(
              _db.siteUpdateAssets.assetId.equals(assetId) &
                  _db.siteUpdates.projectId.equals(projectId) &
                  _db.projects.accountId.equals(accountId),
            ))
            .get();
    return photo.isNotEmpty;
  }
}
