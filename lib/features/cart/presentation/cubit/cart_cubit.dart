import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/domain/repositories/shop_branch_repository.dart';
import 'package:rak_customer/features/cart/domain/apply_shop_branch_availability.dart';
import 'package:rak_customer/features/cart/domain/entities/shopping_cart.dart';
import 'package:rak_customer/features/cart/domain/usecases/get_cart.dart';
import 'package:rak_customer/features/cart/domain/usecases/update_cart_line_quantity.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_product.dart';

sealed class CartState {
  const CartState();
}

class CartLoading extends CartState {
  const CartLoading();
}

class CartEmpty extends CartState {
  const CartEmpty();
}

class CartLoaded extends CartState {
  const CartLoaded(this.cart, {this.notice});
  final ShoppingCart cart;
  final String? notice;
}

class CartError extends CartState {
  const CartError(this.message);
  final String message;
}

class CartCubit extends Cubit<CartState> {
  CartCubit({
    required GetCart getCart,
    required UpdateCartLineQuantity updateCartLineQuantity,
    required ShopBranchRepository shopBranchRepository,
    Stream<ShoppingCart>? cartChanges,
    GetProduct? getProduct,
  }) : _getCart = getCart,
       _updateCartLineQuantity = updateCartLineQuantity,
       _shopBranchRepository = shopBranchRepository,
       _getProduct = getProduct,
       super(const CartLoading()) {
    _branchSub = _shopBranchRepository.watchSelected().skip(1).listen((_) {
      unawaited(_reapplyAvailability());
    });
    _cartSub = cartChanges?.listen((cart) {
      if (!isClosed) unawaited(_emitCart(cart));
    });
  }

  final GetCart _getCart;
  final UpdateCartLineQuantity _updateCartLineQuantity;
  final ShopBranchRepository _shopBranchRepository;
  final GetProduct? _getProduct;
  late final StreamSubscription<ShopBranch> _branchSub;
  StreamSubscription<ShoppingCart>? _cartSub;
  ShoppingCart? _rawCart;
  bool _isLoading = false;

  Future<void> load({
    String? accountId,
    bool silent = false,
    bool forceRefresh = false,
  }) async {
    if (_isLoading && !forceRefresh) return;
    _isLoading = true;
    try {
      if (!silent) emit(const CartLoading());
      final result = await _getCart(accountId: accountId);
      if (isClosed) return;
      if (result.isFailure) {
        emit(CartError(result.failureOrNull!.message));
        return;
      }
      await _emitCart(result.valueOrNull!);
    } finally {
      _isLoading = false;
    }
  }

  Future<void> setQuantity({
    required String lineId,
    required int quantity,
    String? accountId,
  }) async {
    final current = state;
    if (current is CartLoaded) {
      final line = current.cart.lines.where((l) => l.id == lineId).firstOrNull;
      if (line != null && quantity > line.quantity) {
        final maxQty =
            line.availableQuantity ??
            (await _getProduct?.call(line.productId))?.valueOrNull
                ?.availableQuantity;
        if (isClosed) return;
        if (maxQty != null && quantity > maxQty) {
          final msg = maxQty <= 0
              ? '${line.name} is out of stock.'
              : 'Only $maxQty available in stock.';
          emit(CartLoaded(current.cart, notice: msg));
          emit(CartLoaded(current.cart));
          return;
        }
      }
    }
    final result = await _updateCartLineQuantity(
      lineId: lineId,
      quantity: quantity,
      accountId: accountId,
    );
    if (isClosed) return;
    if (result.isFailure) {
      emit(CartError(result.failureOrNull!.message));
      return;
    }
    await _emitCart(result.valueOrNull!);
  }

  Future<void> _emitCart(ShoppingCart cart) async {
    _rawCart = cart;
    if (cart.isEmpty) {
      emit(const CartEmpty());
      return;
    }
    emit(CartLoaded(await _annotate(cart)));
  }

  Future<void> _reapplyAvailability() async {
    final raw = _rawCart;
    if (raw == null || isClosed) return;
    if (raw.isEmpty) {
      emit(const CartEmpty());
      return;
    }
    emit(CartLoaded(await _annotate(raw)));
  }

  Future<ShoppingCart> _annotate(ShoppingCart cart) {
    return applyShopBranchAvailability(
      cart: cart,
      branches: _shopBranchRepository,
    );
  }

  @override
  Future<void> close() {
    _branchSub.cancel();
    _cartSub?.cancel();
    return super.close();
  }
}
