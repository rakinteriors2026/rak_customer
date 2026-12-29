import 'package:rak_customer/core/domain/entities/asset_access.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/repositories/asset_access_repository.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/documents/domain/entities/project_document.dart';
import 'package:rak_customer/features/documents/domain/repositories/document_repository.dart';

class DocumentRemoteRepositoryImpl implements DocumentRepository {
  DocumentRemoteRepositoryImpl({
    required ApiClient api,
    required AssetAccessRepository assetAccess,
  }) : _api = api,
       _assetAccess = assetAccess;

  final ApiClient _api;
  final AssetAccessRepository _assetAccess;

  @override
  Future<Result<List<ProjectDocument>>> getDocuments({
    required String accountId,
    required String projectId,
  }) async {
    try {
      final raw = await _api.get(
        'project-documents',
        auth: ApiAuthMode.required,
        query: {'projectId': projectId},
      );
      final data = raw as Map<String, dynamic>;
      final items = JsonParsers.mapList(data['items'])
          .map(
            (doc) => ProjectDocument(
              id: JsonParsers.str(doc['id']),
              projectId: JsonParsers.str(doc['projectId'], projectId),
              type: JsonParsers.str(doc['type'], 'document'),
              title: JsonParsers.nullableStr(doc['title']) ?? 'Document',
              assetId: JsonParsers.str(doc['assetId']),
              createdAt: JsonParsers.dateTime(doc['createdAt']),
            ),
          )
          .toList(growable: false);
      return Success(items);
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
