import 'package:rak_customer/core/domain/entities/home_showcase_item.dart';
import 'package:rak_customer/core/domain/repositories/home_showcase_repository.dart';
import 'package:rak_customer/features/showcase/domain/repositories/showcase_repository.dart';

/// Bridges the showcase feature to the storefront home through the shared
/// [HomeShowcaseRepository] contract in core/domain.
class HomeShowcaseRepositoryImpl implements HomeShowcaseRepository {
  HomeShowcaseRepositoryImpl(this._repository);

  final ShowcaseRepository _repository;
  List<HomeShowcaseItem>? _cache;

  @override
  Future<List<HomeShowcaseItem>> featured() async {
    if (_cache != null) return _cache!;
    final result = await _repository.getProjects();
    final projects = result.valueOrNull;
    if (projects == null) return const [];
    _cache = [
      for (final project in projects)
        HomeShowcaseItem(
          id: project.id,
          title: project.title,
          styleLabel: project.styleLabel,
          locationLabel: project.locationLabel,
          coverAsset: project.coverAsset,
        ),
    ];
    return _cache!;
  }
}
