import 'package:rak_customer/core/domain/entities/page_result.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/repositories/asset_access_repository.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/updates/domain/entities/asset_access.dart';
import 'package:rak_customer/features/updates/domain/entities/site_update.dart';
import 'package:rak_customer/features/updates/domain/repositories/updates_repository.dart';

class UpdatesRemoteRepositoryImpl implements UpdatesRepository {
  UpdatesRemoteRepositoryImpl({
    required ApiClient api,
    required AssetAccessRepository assetAccess,
  }) : _api = api,
       _assetAccess = assetAccess;

  final ApiClient _api;
  final AssetAccessRepository _assetAccess;

  @override
  Future<Result<PageResult<SiteUpdate>>> getProjectUpdates({
    required String accountId,
    required String projectId,
    String? cursor,
    int pageSize = 20,
  }) async {
    try {
      final raw = await _api.get(
        'project-updates',
        auth: ApiAuthMode.required,
        query: {
          'projectId': projectId,
          'cursor': cursor ?? '0',
          'limit': '$pageSize',
        },
      );
      final data = raw as Map<String, dynamic>;
      final items = JsonParsers.mapList(data['items'])
          .map(_parseUpdate)
          .toList(growable: false);
      return Success(
        PageResult(
          items: items,
          nextCursor: JsonParsers.nullableStr(data['nextCursor']),
        ),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AssetAccess>> requestAssetAccess({
    required String accountId,
    required String assetId,
    required String projectId,
  }) {
    return _assetAccess.requestAssetAccess(
      accountId: accountId,
      assetId: assetId,
      projectId: projectId,
    );
  }

  SiteUpdate _parseUpdate(Map<String, dynamic> json) {
    final assets = JsonParsers.mapList(json['assets'])
        .asMap()
        .entries
        .map(
          (entry) => SiteUpdateAssetRef(
            assetId: JsonParsers.nullableStr(entry.value['assetId']) ??
                JsonParsers.str(entry.value['id']),
            sortIndex: JsonParsers.intVal(entry.value['sortIndex'], entry.key),
          ),
        )
        .toList(growable: false);
    return SiteUpdate(
      id: JsonParsers.str(json['id']),
      projectId: JsonParsers.str(json['projectId']),
      published: JsonParsers.boolVal(json['published'], true),
      note: JsonParsers.nullableStr(json['note']),
      eventAt: JsonParsers.dateTime(json['eventAt']),
      sortCursor: JsonParsers.str(json['sortCursor'], JsonParsers.str(json['id'])),
      assets: assets,
    );
  }
}
