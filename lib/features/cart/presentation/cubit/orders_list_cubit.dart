import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/features/cart/domain/entities/shop_order.dart';
import 'package:rak_customer/features/cart/domain/usecases/list_shop_orders.dart';

sealed class OrdersListState {
  const OrdersListState();
}

class OrdersListLoading extends OrdersListState {
  const OrdersListLoading();
}

class OrdersListEmpty extends OrdersListState {
  const OrdersListEmpty();
}

class OrdersListLoaded extends OrdersListState {
  const OrdersListLoaded(this.orders);
  final List<ShopOrder> orders;
}

class OrdersListError extends OrdersListState {
  const OrdersListError(this.message);
  final String message;
}

class OrdersListCubit extends Cubit<OrdersListState> {
  OrdersListCubit({
    required ListShopOrders listShopOrders,
    required this.accountId,
  }) : _listShopOrders = listShopOrders,
       super(const OrdersListLoading());

  final ListShopOrders _listShopOrders;
  final String accountId;
  bool _isLoading = false;
  bool _hasLoaded = false;

  Future<void> load({bool forceRefresh = false}) async {
    if (_isLoading) return;
    if (_hasLoaded &&
        !forceRefresh &&
        (state is OrdersListLoaded || state is OrdersListEmpty)) {
      return;
    }
    _isLoading = true;
    try {
      emit(const OrdersListLoading());
      final result = await _listShopOrders(accountId: accountId);
      if (isClosed) return;
      result.fold(
        onSuccess: (orders) {
          _hasLoaded = true;
          emit(
            orders.isEmpty ? const OrdersListEmpty() : OrdersListLoaded(orders),
          );
        },
        onFailure: (failure) => emit(OrdersListError(failure.message)),
      );
    } finally {
      _isLoading = false;
    }
  }
}
