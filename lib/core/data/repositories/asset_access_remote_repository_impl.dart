import 'package:rak_customer/core/domain/entities/asset_access.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/repositories/asset_access_repository.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';

class AssetAccessRemoteRepositoryImpl implements AssetAccessRepository {
  AssetAccessRemoteRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Result<AssetAccess>> requestAssetAccess({
    required String accountId,
    required String assetId,
    required String projectId,
  }) async {
    try {
      final raw = await _api.post(
        'asset-access',
        auth: ApiAuthMode.required,
        body: {'assetId': assetId},
      );
      final data = raw as Map<String, dynamic>;
      return Success(
        AssetAccess(
          assetId: JsonParsers.str(data['assetId'], assetId),
          signedUrl: JsonParsers.str(data['signedUrl']),
          expiresAt: JsonParsers.dateTime(data['expiresAt']),
          visualHint: JsonParsers.str(data['visualHint'], 'document'),
          caption: JsonParsers.nullableStr(data['caption']),
        ),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }
}
