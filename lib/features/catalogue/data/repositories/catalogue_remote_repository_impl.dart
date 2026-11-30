import 'package:rak_customer/core/config/api_config.dart';
import 'package:rak_customer/core/domain/entities/page_result.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/catalogue_repository.dart';

class CatalogueRemoteRepositoryImpl implements CatalogueRepository {
  CatalogueRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final Map<String, CatalogueProduct> _detailCache = {};
  final Map<String, Future<Result<CatalogueProduct>>> _inFlightDetails = {};
  List<CatalogueCategory>? _categoriesCache;
  Future<Result<List<CatalogueCategory>>>? _inFlightCategories;

  @override
  Future<Result<List<CatalogueCategory>>> getCategories() {
    final cached = _categoriesCache;
    if (cached != null) return Future.value(Success(cached));
    final active = _inFlightCategories;
    if (active != null) return active;
    final future = _fetchCategories();
    _inFlightCategories = future;
    return future.whenComplete(() => _inFlightCategories = null);
  }

  Future<Result<List<CatalogueCategory>>> _fetchCategories() async {
    try {
      final raw = await _api.get('categories', auth: ApiAuthMode.optional);
      final data = raw as Map<String, dynamic>;
      final rows = JsonParsers.mapList(data['data']);
      final categories = rows
          .map(
            (row) => CatalogueCategory(
              id: JsonParsers.str(row['id']),
              name: JsonParsers.str(row['name']),
            ),
          )
          .toList(growable: false);
      if (categories.isNotEmpty) {
        _categoriesCache = categories;
      }
      return Success(categories);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<PageResult<CatalogueProduct>>> getProducts({
    String? categoryId,
    String? cursor,
  }) async {
    try {
      final raw = await _api.get(
        'products',
        auth: ApiAuthMode.optional,
        query: {
          if (categoryId != null) 'product_range': categoryId,
          if (cursor != null) 'cursor': cursor,
        },
      );
      final data = raw as Map<String, dynamic>;
      final rows = JsonParsers.mapList(data['data']);
      final items = rows.map(_fromListRow).toList(growable: false);
      return Success(PageResult(items: items));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<CatalogueProduct>> getProduct(String id) {
    final cached = _detailCache[id];
    if (cached != null) return Future.value(Success(cached));
    final active = _inFlightDetails[id];
    if (active != null) return active;

    final future = _fetchProduct(id);
    _inFlightDetails[id] = future;
    return future.whenComplete(() => _inFlightDetails.remove(id));
  }

  Future<Result<CatalogueProduct>> _fetchProduct(String id) async {
    try {
      final raw = await _api.get(
        'product-detail',
        auth: ApiAuthMode.none,
        query: {'productId': id},
      );
      final product = _fromDetail(raw as Map<String, dynamic>);
      _detailCache[id] = product;
      return Success(product);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  CatalogueProduct _fromListRow(Map<String, dynamic> row) {
    final image = JsonParsers.nullableStr(row['item_image']);
    final resolvedImage = _resolveImageUrl(image);
    final name = JsonParsers.str(row['name']);
    final priceMinor = JsonParsers.nullableInt(row['priceMinor']);
    final salesModeStr = JsonParsers.nullableStr(row['salesMode']);
    final salesMode = salesModeStr != null
        ? salesModeFromApi(salesModeStr)
        : (priceMinor != null ? SalesMode.fixedPrice : SalesMode.quotationOnly);
    return CatalogueProduct(
      id: JsonParsers.nullableStr(row['item_id']) ?? JsonParsers.str(row['id']),
      categoryId:
          JsonParsers.nullableStr(row['product_range']) ??
          JsonParsers.str(row['categoryId']),
      name: name,
      description: JsonParsers.str(row['description']),
      salesMode: salesMode,
      priceMinor: priceMinor,
      currency: JsonParsers.str(row['currency'], 'INR'),
      specs:
          JsonParsers.nullableStr(row['unit_of_measure']) ??
          JsonParsers.str(row['specs']),
      imageHint:
          JsonParsers.nullableStr(row['imageHint']) ??
          _inferImageHint(name, image),
      imageUrls: resolvedImage != null ? [resolvedImage] : const [],
      availableQuantity: _parseAvailableQuantity(row),
    );
  }

  String? _resolveImageUrl(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('assets/')) {
      return raw;
    }
    final cleaned = raw.startsWith('/') ? raw.substring(1) : raw;
    return Uri.parse(ApiConfig.baseUrl).resolve('/$cleaned').toString();
  }

  String _inferImageHint(String name, String? image) {
    final text = '$name ${image ?? ''}'.toLowerCase();
    if (text.contains('sofa') || text.contains('couch')) return 'sofa';
    if (text.contains('chair') || text.contains('stool')) return 'chair';
    if (text.contains('light') ||
        text.contains('lamp') ||
        text.contains('pendant')) {
      return 'light';
    }
    if (text.contains('wardrobe') || text.contains('cabinet'))
      return 'wardrobe';
    if (text.contains('rug') || text.contains('carpet')) return 'rug';
    return 'table';
  }

  CatalogueProduct _fromDetail(Map<String, dynamic> row) {
    final imageUrls = JsonParsers.stringList(row['imageUrls']);
    return CatalogueProduct(
      id: JsonParsers.str(row['id']),
      categoryId: JsonParsers.str(row['categoryId']),
      name: JsonParsers.str(row['name']),
      description: JsonParsers.str(row['description']),
      salesMode: salesModeFromApi(
        JsonParsers.str(row['salesMode'], 'fixed_price'),
      ),
      priceMinor: JsonParsers.nullableInt(row['priceMinor']),
      currency: JsonParsers.str(row['currency'], 'INR'),
      specs: JsonParsers.str(row['specs']),
      imageHint: JsonParsers.nullableStr(row['imageHint']) ?? 'table',
      imageUrls: imageUrls,
      modelGlbUrl: JsonParsers.nullableStr(row['modelGlbUrl']),
      modelUsdzUrl: JsonParsers.nullableStr(row['modelUsdzUrl']),
      spinFrameUrls: JsonParsers.stringList(row['spinFrameUrls']),
      availableQuantity: _parseAvailableQuantity(row),
    );
  }

  int? _parseAvailableQuantity(Map<String, dynamic> row) {
    final explicit =
        JsonParsers.nullableInt(row['availableQuantity']) ??
        JsonParsers.nullableInt(row['available_quantity']) ??
        JsonParsers.nullableInt(row['availableQty']) ??
        JsonParsers.nullableInt(row['available_qty']) ??
        JsonParsers.nullableInt(row['stock']) ??
        JsonParsers.nullableInt(row['stockQuantity']) ??
        JsonParsers.nullableInt(row['stock_quantity']) ??
        JsonParsers.nullableInt(row['stockQty']) ??
        JsonParsers.nullableInt(row['stock_qty']) ??
        JsonParsers.nullableInt(row['inStockQty']) ??
        JsonParsers.nullableInt(row['in_stock_qty']) ??
        JsonParsers.nullableInt(row['quantity']) ??
        JsonParsers.nullableInt(row['qty']);
    if (explicit != null) return explicit;
    final rawSpecs =
        JsonParsers.nullableStr(row['unit_of_measure']) ??
        JsonParsers.nullableStr(row['specs']);
    if (rawSpecs != null &&
        RegExp(r'^\d+(\.\d+)?$').hasMatch(rawSpecs.trim())) {
      return JsonParsers.nullableInt(rawSpecs);
    }
    return null;
  }
}
