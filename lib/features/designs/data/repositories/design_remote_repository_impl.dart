import 'package:rak_customer/core/domain/entities/asset_access.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/repositories/asset_access_repository.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/designs/domain/entities/approved_design.dart';
import 'package:rak_customer/features/designs/domain/repositories/design_repository.dart';

class DesignRemoteRepositoryImpl implements DesignRepository {
  DesignRemoteRepositoryImpl({
    required ApiClient api,
    required AssetAccessRepository assetAccess,
  }) : _api = api,
       _assetAccess = assetAccess;

  final ApiClient _api;
  final AssetAccessRepository _assetAccess;

  @override
  Future<Result<List<ApprovedDesign>>> getDesigns({
    required String accountId,
    required String projectId,
  }) async {
    try {
      final raw = await _api.get(
        'get-designs',
        auth: ApiAuthMode.optional,
        query: {'admission_id': projectId},
      );
      final rows = raw is List
          ? JsonParsers.mapList(raw)
          : JsonParsers.mapList((raw as Map<String, dynamic>)['items']);
      final designs = rows.map((row) {
        final id = JsonParsers.str(row['id']);
        final designId = JsonParsers.nullableStr(row['design_id']);
        final tag = JsonParsers.nullableStr(row['tag']);
        final filesCount = JsonParsers.nullableStr(row['filescount']);
        final uploadedDate = JsonParsers.nullableStr(row['uploaded_date']);
        final title = JsonParsers.nullableStr(row['title']) ??
            (tag != null ? 'Design $tag' : 'Design #${designId ?? id}');
        final versionLabel = JsonParsers.nullableStr(row['versionLabel']) ??
            [
              if (filesCount != null) '$filesCount files',
              if (uploadedDate != null) uploadedDate.split(' ').first,
            ].join(' · ');
        final assetIds = JsonParsers.stringList(row['assetIds']);
        return ApprovedDesign(
          id: id,
          projectId: JsonParsers.nullableStr(row['work_id']) ?? projectId,
          title: title,
          versionLabel: versionLabel.isEmpty ? 'Approved' : versionLabel,
          assetIds: assetIds.isEmpty ? ['med_$id'] : assetIds,
        );
      }).toList(growable: false);
      return Success(designs);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AssetAccess>> requestAccess({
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
}
