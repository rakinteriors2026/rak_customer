import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/showcase/domain/entities/showcase_project.dart';
import 'package:rak_customer/features/showcase/domain/repositories/showcase_repository.dart';

class ShowcaseRemoteRepositoryImpl implements ShowcaseRepository {
  ShowcaseRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final Map<String, ShowcaseProject> _detailCache = {};
  final Map<String, Future<Result<ShowcaseProject>>> _inFlightDetails = {};

  @override
  Future<Result<List<ShowcaseProject>>> getProjects() async {
    try {
      final raw = await _api.get('showcase', auth: ApiAuthMode.optional);
      final items = raw is List
          ? JsonParsers.mapList(raw)
          : JsonParsers.mapList(
              (raw as Map<String, dynamic>)['items'] ?? raw['data'],
            );
      return Success(items.map(_fromJson).toList(growable: false));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ShowcaseProject>> getProject(String id) {
    final cached = _detailCache[id];
    if (cached != null) return Future.value(Success(cached));
    final active = _inFlightDetails[id];
    if (active != null) return active;

    final future = _fetchProject(id);
    _inFlightDetails[id] = future;
    return future.whenComplete(() => _inFlightDetails.remove(id));
  }

  Future<Result<ShowcaseProject>> _fetchProject(String id) async {
    try {
      final raw = await _api.get(
        'showcase-detail',
        auth: ApiAuthMode.optional,
        query: {'projectId': id},
      );
      final project = _fromJson(raw as Map<String, dynamic>);
      _detailCache[id] = project;
      return Success(project);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  ShowcaseProject _fromJson(Map<String, dynamic> json) {
    final gallery = JsonParsers.mapList(json['gallery'])
        .map(
          (g) => ShowcaseImage(
            asset: JsonParsers.str(g['asset'], 'living'),
            caption: JsonParsers.nullableStr(g['caption']),
          ),
        )
        .toList(growable: false);
    final pieces = JsonParsers.mapList(json['pieces'])
        .map(
          (p) => ShowcasePiece(
            name: JsonParsers.str(p['name']),
            categoryLabel: JsonParsers.str(p['categoryLabel']),
            imageAsset: JsonParsers.str(p['imageAsset'], 'table'),
            productId: JsonParsers.nullableStr(p['productId']),
            note: JsonParsers.nullableStr(p['note']),
          ),
        )
        .toList(growable: false);
    return ShowcaseProject(
      id: JsonParsers.str(json['id']),
      title: JsonParsers.str(json['title']),
      styleLabel: JsonParsers.str(json['styleLabel']),
      locationLabel: JsonParsers.str(json['locationLabel']),
      homeType: JsonParsers.str(json['homeType']),
      summary: JsonParsers.str(json['summary']),
      story: JsonParsers.str(json['story']),
      scopeLabel: JsonParsers.str(json['scopeLabel']),
      coverAsset: JsonParsers.nullableStr(json['coverAsset']) ??
          JsonParsers.nullableStr(json['coverImage']) ??
          JsonParsers.str(json['image'], 'living'),
      gallery: gallery,
      pieces: pieces,
    );
  }
}
