import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/features/cart/domain/entities/shopping_cart.dart';
import 'package:rak_customer/features/cart/domain/repositories/cart_repository.dart';
import 'package:rak_customer/features/cart/domain/usecases/get_cart.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_product.dart';

sealed class ProductDetailState {
  const ProductDetailState();
}

class ProductDetailLoading extends ProductDetailState {
  const ProductDetailLoading();
}

class ProductDetailLoaded extends ProductDetailState {
  const ProductDetailLoaded(
    this.product, {
    this.busy = false,
    this.notice,
    this.cartQuantity = 0,
  });
  final CatalogueProduct product;
  final bool busy;
  final String? notice;
  final int cartQuantity;
}

class ProductDetailError extends ProductDetailState {
  const ProductDetailError(this.message);
  final String message;
}

class ProductDetailCubit extends Cubit<ProductDetailState> {
  ProductDetailCubit({
    required GetProduct getProduct,
    GetCart? getCart,
    CartRepository? cartRepository,
  }) : _getProduct = getProduct,
       _getCart = getCart,
       super(const ProductDetailLoading()) {
    _cartSub = cartRepository?.changes.listen(_syncCart);
  }

  final GetProduct _getProduct;
  final GetCart? _getCart;
  StreamSubscription<ShoppingCart>? _cartSub;
  bool _isLoading = false;
  String? _attemptedId;

  void _syncCart(ShoppingCart cart) {
    final id = _attemptedId;
    final current = state;
    if (id == null || current is! ProductDetailLoaded || isClosed) return;
    final cartQty = cart.lines
        .where((line) => line.productId == id)
        .fold<int>(0, (sum, line) => sum + line.quantity);
    if (cartQty != current.cartQuantity) {
      emit(
        ProductDetailLoaded(
          current.product,
          busy: current.busy,
          cartQuantity: cartQty,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _cartSub?.cancel();
    return super.close();
  }

  Future<void> load(
    String id, {
    String? accountId,
    bool forceRefresh = false,
  }) async {
    if (_isLoading) return;
    if (!forceRefresh && _attemptedId == id) return;
    _isLoading = true;
    _attemptedId = id;
    try {
      emit(const ProductDetailLoading());
      final productFuture = _getProduct(id);
      final cartFuture = _getCart?.call(accountId: accountId);
      final result = await productFuture;
      final cartResult = cartFuture == null ? null : await cartFuture;
      if (isClosed) return;
      final cartQty =
          cartResult?.valueOrNull?.lines
              .where((line) => line.productId == id)
              .fold<int>(0, (sum, line) => sum + line.quantity) ??
          0;
      result.fold(
        onSuccess: (product) =>
            emit(ProductDetailLoaded(product, cartQuantity: cartQty)),
        onFailure: (failure) => emit(ProductDetailError(failure.message)),
      );
    } finally {
      _isLoading = false;
    }
  }

  void showNotice(String notice) {
    final current = state;
    if (current is ProductDetailLoaded) {
      emit(
        ProductDetailLoaded(
          current.product,
          notice: notice,
          cartQuantity: current.cartQuantity,
        ),
      );
    }
  }

  void markAddedToCart({String notice = 'Added to cart'}) {
    final current = state;
    if (current is ProductDetailLoaded) {
      emit(
        ProductDetailLoaded(
          current.product,
          notice: notice,
          cartQuantity: current.cartQuantity + 1,
        ),
      );
    }
  }
}
