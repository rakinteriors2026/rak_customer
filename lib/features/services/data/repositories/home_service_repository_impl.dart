import 'package:rak_customer/core/domain/entities/home_service_item.dart';
import 'package:rak_customer/core/domain/repositories/home_service_repository.dart';
import 'package:rak_customer/features/services/domain/repositories/service_repository.dart';

/// Bridges the services feature to the storefront home through the shared
/// [HomeServiceRepository] contract in core/domain.
class HomeServiceRepositoryImpl implements HomeServiceRepository {
  HomeServiceRepositoryImpl(this._repository);

  final ServiceRepository _repository;
  List<HomeServiceItem>? _cache;

  @override
  Future<List<HomeServiceItem>> featured() async {
    if (_cache != null) return _cache!;
    final result = await _repository.getServices();
    final services = result.valueOrNull;
    if (services == null) return const [];
    _cache = [
      for (final service in services)
        HomeServiceItem(
          id: service.id,
          name: service.name,
          tagline: service.tagline,
          heroAsset: service.heroAsset,
        ),
    ];
    return _cache!;
  }
}
