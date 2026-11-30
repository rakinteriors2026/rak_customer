import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';

abstract class WishlistRepository {
  Future<Result<List<CatalogueProduct>>> getWishlist();
  Future<Result<List<CatalogueProduct>>> addToWishlist(String productId);
  Future<Result<List<CatalogueProduct>>> removeFromWishlist(String productId);
}
