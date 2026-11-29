import 'package:rak_customer/core/config/api_config.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/wishlist_repository.dart';

class WishlistRemoteRepositoryImpl
    implements WishlistRepository, SessionScoped {
  WishlistRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  List<CatalogueProduct>? _cache;
  Future<Result<List<CatalogueProduct>>>? _inFlight;

  @override
  Future<void> clearSession() async {
    _cache = null;
  }

  @override
  Future<Result<List<CatalogueProduct>>> getWishlist() {
    final cached = _cache;
    if (cached != null) return Future.value(Success(cached));
    final active = _inFlight;
    if (active != null) return active;
    final future = _fetchWishlist();
    _inFlight = future;
    return future.whenComplete(() => _inFlight = null);
  }

  Future<Result<List<CatalogueProduct>>> _fetchWishlist() async {
    try {
      final raw = await _api.get('wishlist', auth: ApiAuthMode.required);
      final items = _parseItems(raw as Map<String, dynamic>);
      _cache = items;
      return Success(items);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<List<CatalogueProduct>>> addToWishlist(String productId) async {
    try {
      final raw = await _api.post(
        'add-wishlist',
        auth: ApiAuthMode.required,
        body: {'productId': productId},
      );
      final items = _parseItems(raw as Map<String, dynamic>);
      _cache = items;
      return Success(items);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<List<CatalogueProduct>>> removeFromWishlist(
    String productId,
  ) async {
    try {
      final raw = await _api.delete(
        'remove-wishlist',
        auth: ApiAuthMode.required,
        query: {'productId': productId},
      );
      final items = _parseItems(raw as Map<String, dynamic>);
      _cache = items;
      return Success(items);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  List<CatalogueProduct> _parseItems(Map<String, dynamic> data) {
    return JsonParsers.mapList(data['items'])
        .map(_parseProduct)
        .toList(growable: false);
  }

  CatalogueProduct _parseProduct(Map<String, dynamic> row) {
    final priceMinor = JsonParsers.nullableInt(row['priceMinor']);
    final salesModeStr = JsonParsers.nullableStr(row['salesMode']);
    final salesMode = salesModeStr != null
        ? salesModeFromApi(salesModeStr)
        : (priceMinor != null ? SalesMode.fixedPrice : SalesMode.quotationOnly);
    final rawImage =
        JsonParsers.nullableStr(row['productImage']) ??
        JsonParsers.nullableStr(row['imageUrl']) ??
        JsonParsers.nullableStr(row['item_image']);
    final resolvedImage = _resolveImageUrl(rawImage);
    return CatalogueProduct(
      id:
          JsonParsers.nullableStr(row['productId']) ??
          JsonParsers.str(row['id']),
      categoryId: JsonParsers.str(row['categoryId']),
      name: JsonParsers.str(row['name']),
      description: JsonParsers.str(row['description']),
      salesMode: salesMode,
      priceMinor: priceMinor,
      currency: JsonParsers.str(row['currency'], 'INR'),
      specs: JsonParsers.str(row['specs']),
      imageHint: JsonParsers.nullableStr(row['imageHint']) ?? 'table',
      imageUrls: resolvedImage != null ? [resolvedImage] : const [],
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
}
