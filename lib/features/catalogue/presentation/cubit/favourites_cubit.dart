import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/domain/repositories/wishlist_repository.dart';

class FavouritesCubit extends Cubit<Set<String>> implements SessionScoped {
  FavouritesCubit({WishlistRepository? wishlistRepository})
    : _wishlistRepository = wishlistRepository,
      super(const {});

  final WishlistRepository? _wishlistRepository;
  List<CatalogueProduct> _items = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;

  List<CatalogueProduct> get items => _items;
  bool get isLoading => _isLoading;

  Future<void> load({bool forceRefresh = false}) async {
    final repo = _wishlistRepository;
    if (repo == null || _isLoading) return;
    if (_hasLoaded && !forceRefresh) return;
    _isLoading = true;
    try {
      final result = await repo.getWishlist();
      if (isClosed) return;
      result.fold(
        onSuccess: (products) {
          _hasLoaded = true;
          _items = products;
          emit(products.map((p) => p.id).toSet());
        },
        onFailure: (_) {},
      );
    } finally {
      _isLoading = false;
    }
  }

  Future<String?> toggle(String productId) async {
    final previous = state;
    final adding = !previous.contains(productId);
    final next = {...previous};
    if (adding) {
      next.add(productId);
    } else {
      next.remove(productId);
    }
    emit(next);

    final repo = _wishlistRepository;
    if (repo == null) return null;

    final result = adding
        ? await repo.addToWishlist(productId)
        : await repo.removeFromWishlist(productId);
    if (isClosed) return null;

    return result.fold(
      onSuccess: (products) {
        _hasLoaded = true;
        _items = products;
        emit(products.map((p) => p.id).toSet());
        return null;
      },
      onFailure: (failure) {
        emit(previous);
        return failure.message;
      },
    );
  }

  // F-07: favourites are per-account; drop them on sign-out / account switch.
  @override
  void clearSession() {
    _items = const [];
    _hasLoaded = false;
    _isLoading = false;
    if (!isClosed) emit(const {});
  }
}
