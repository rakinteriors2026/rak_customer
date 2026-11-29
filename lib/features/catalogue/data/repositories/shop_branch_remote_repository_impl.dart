import 'dart:async';

import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/repositories/shop_branch_repository.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';

class ShopBranchRemoteRepositoryImpl implements ShopBranchRepository {
  ShopBranchRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final _controller = StreamController<ShopBranch>.broadcast();
  ShopBranch _selected = ShopBranch.kochi;
  List<ShopBranch>? _cachedBranches;
  Future<Result<List<ShopBranch>>>? _inFlightList;

  @override
  Future<Result<List<ShopBranch>>> listBranches() {
    final cached = _cachedBranches;
    if (cached != null) return Future.value(Success(cached));
    final active = _inFlightList;
    if (active != null) return active;
    final future = _fetchBranches();
    _inFlightList = future;
    return future.whenComplete(() => _inFlightList = null);
  }

  Future<Result<List<ShopBranch>>> _fetchBranches() async {
    try {
      final raw = await _api.get('branches', auth: ApiAuthMode.optional);
      final rawItems = raw is List
          ? JsonParsers.mapList(raw)
          : JsonParsers.mapList(
              (raw as Map<String, dynamic>)['items'] ?? raw['data'],
            );
      final branches = rawItems
          .map(
            (b) => ShopBranch(
              id: JsonParsers.str(b['id']),
              name: JsonParsers.str(b['name']),
              area: JsonParsers.nullableStr(b['area']) ?? '',
            ),
          )
          .toList(growable: false);
      if (branches.isNotEmpty) {
        _cachedBranches = branches;
        if (!branches.any((b) => b.id == _selected.id)) {
          _selected = branches.first;
        }
      }
      return Success(branches);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ShopBranch>> selectedBranch() async {
    if (_cachedBranches == null) {
      await listBranches();
    }
    return Success(_selected);
  }

  @override
  Stream<ShopBranch> watchSelected() async* {
    yield _selected;
    yield* _controller.stream;
  }

  @override
  Future<Result<ShopBranch>> selectBranch(String id) async {
    final branches =
        _cachedBranches ?? (await listBranches()).valueOrNull ?? ShopBranch.all;
    final match = branches.where((b) => b.id == id).firstOrNull;
    if (match == null) {
      return const Err(NotFoundFailure('That branch is not available.'));
    }
    _selected = match;
    if (!_controller.isClosed) _controller.add(_selected);
    return Success(_selected);
  }

  @override
  Future<Result<bool>> isProductAvailable({
    required String productId,
    String? branchId,
  }) async {
    try {
      final targetBranch = branchId ?? _selected.id;
      final raw = await _api.get(
        'branch-availability',
        auth: ApiAuthMode.none,
        query: {'branchId': targetBranch, 'productId': productId},
      );
      final data = raw as Map<String, dynamic>;
      return Success(JsonParsers.boolVal(data['available'], true));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  void dispose() {
    _controller.close();
  }
}
