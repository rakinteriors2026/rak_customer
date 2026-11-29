import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/services/domain/entities/interior_service.dart';
import 'package:rak_customer/features/services/domain/repositories/service_repository.dart';

class ServiceRemoteRepositoryImpl implements ServiceRepository {
  ServiceRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final Map<String, InteriorService> _detailCache = {};
  final Map<String, Future<Result<InteriorService>>> _inFlightDetails = {};

  @override
  Future<Result<List<InteriorService>>> getServices() async {
    try {
      final raw = await _api.get('services', auth: ApiAuthMode.optional);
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
  Future<Result<InteriorService>> getService(String id) {
    final cached = _detailCache[id];
    if (cached != null) return Future.value(Success(cached));
    final active = _inFlightDetails[id];
    if (active != null) return active;

    final future = _fetchService(id);
    _inFlightDetails[id] = future;
    return future.whenComplete(() => _inFlightDetails.remove(id));
  }

  Future<Result<InteriorService>> _fetchService(String id) async {
    try {
      final raw = await _api.get(
        'service-detail',
        auth: ApiAuthMode.optional,
        query: {'serviceId': id},
      );
      final service = _fromJson(raw as Map<String, dynamic>);
      _detailCache[id] = service;
      return Success(service);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  InteriorService _fromJson(Map<String, dynamic> json) {
    final steps = JsonParsers.mapList(json['steps'])
        .map(
          (step) => ServiceStep(
            title: JsonParsers.str(step['title']),
            detail: JsonParsers.str(step['detail']),
          ),
        )
        .toList(growable: false);
    return InteriorService(
      id: JsonParsers.str(json['id']),
      name: JsonParsers.str(json['name']),
      tagline: JsonParsers.str(json['tagline']),
      heroAsset: JsonParsers.str(json['heroAsset'], 'kitchen'),
      summary: JsonParsers.str(json['summary']),
      description: JsonParsers.str(json['description']),
      durationLabel: JsonParsers.str(json['durationLabel']),
      startingPriceLabel: JsonParsers.str(json['startingPriceLabel']),
      highlights: JsonParsers.stringList(json['highlights']),
      steps: steps,
    );
  }
}
