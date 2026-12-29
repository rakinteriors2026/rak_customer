import 'dart:async';

import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/cart/domain/entities/shopping_cart.dart';
import 'package:rak_customer/features/cart/domain/repositories/cart_repository.dart';
import 'package:uuid/uuid.dart';

class CartRemoteRepositoryImpl implements CartRepository, SessionScoped {
  CartRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final String _guestCartId = 'guest_${const Uuid().v4()}';
  final StreamController<ShoppingCart> _changesController =
      StreamController<ShoppingCart>.broadcast();
  final Map<String, ShoppingCart> _cache = {};
  final Map<String, Future<Result<ShoppingCart>>> _inFlightGetCart = {};

  @override
  Stream<ShoppingCart> get changes => _changesController.stream;

  String _cacheKey(String? accountId) => accountId ?? '';

  ShoppingCart _publish(String? accountId, ShoppingCart cart) {
    _cache[_cacheKey(accountId)] = cart;
    if (!_changesController.isClosed) {
      _changesController.add(cart);
    }
    return cart;
  }

  @override
  Future<void> clearSession() async {
    _cache.clear();
  }

  @override
  Future<Result<ShoppingCart>> getCart({String? accountId}) {
    final key = _cacheKey(accountId);
    final cached = _cache[key];
    if (cached != null) return Future.value(Success(cached));
    return _fetchCart(accountId: accountId);
  }

  Future<Result<ShoppingCart>> _fetchCart({
    String? accountId,
    bool allowRefreshOnGuest = true,
  }) {
    final key = _cacheKey(accountId);
    return _inFlightGetCart.putIfAbsent(key, () async {
      try {
        final raw = await _api.get(
          'get-cart',
          auth: ApiAuthMode.optional,
          query: accountId == null ? {'cartId': _guestCartId} : const {},
        );
        final cart = _parseCart(raw as Map<String, dynamic>);
        // PDF spec: get-cart does not return 401 when the access token has
        // expired — it silently returns a guest cart whose id starts with
        // `cart_guest_`. Refresh once and re-fetch if signed in.
        if (allowRefreshOnGuest &&
            accountId != null &&
            cart.id.startsWith('cart_guest_')) {
          final refreshed = await _api.refreshSession();
          if (refreshed) {
            final retryRaw = await _api.get(
              'get-cart',
              auth: ApiAuthMode.optional,
            );
            return Success(
              _publish(accountId, _parseCart(retryRaw as Map<String, dynamic>)),
            );
          }
        }
        return Success(_publish(accountId, cart));
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _inFlightGetCart.remove(key);
      }
    });
  }

  @override
  Future<Result<ShoppingCart>> addItem({
    required String productId,
    String? accountId,
  }) async {
    try {
      final raw = await _api.post(
        'add-cart-item',
        auth: ApiAuthMode.optional,
        body: {
          'productId': productId,
          if (accountId == null) 'cartId': _guestCartId,
        },
      );
      final parsed = _parseCart(raw as Map<String, dynamic>);
      // add-cart-item omits deliveryMinor & payment; re-fetch get-cart so
      // pricing and payment availability stay accurate.
      _cache.remove(_cacheKey(accountId));
      final refreshed = await _fetchCart(accountId: accountId);
      return refreshed.fold(
        onSuccess: (cart) => Success(cart),
        onFailure: (_) => Success(_publish(accountId, parsed)),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ShoppingCart>> setLineQuantity({
    required String lineId,
    required int quantity,
    String? accountId,
  }) async {
    try {
      final raw = await _api.patch(
        'update-cart-line',
        auth: ApiAuthMode.optional,
        body: {
          'lineId': lineId,
          'quantity': quantity,
          if (accountId == null) 'cartId': _guestCartId,
        },
      );
      final parsed = _parseCart(raw as Map<String, dynamic>);
      // update-cart-line omits deliveryMinor & payment; re-fetch get-cart.
      _cache.remove(_cacheKey(accountId));
      final refreshed = await _fetchCart(accountId: accountId);
      return refreshed.fold(
        onSuccess: (cart) => Success(cart),
        onFailure: (_) => Success(_publish(accountId, parsed)),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  ShoppingCart _parseCart(Map<String, dynamic> json) {
    final lines = JsonParsers.mapList(json['lines'])
        .map(
          (line) => CartLine(
            id: JsonParsers.str(line['id']),
            productId:
                JsonParsers.nullableStr(line['productId']) ??
                JsonParsers.nullableStr(line['product_id']) ??
                JsonParsers.str(line['item_id']),
            name: JsonParsers.str(line['name']),
            unitPriceMinor: JsonParsers.intVal(line['unitPriceMinor']),
            currency: JsonParsers.str(line['currency'], 'INR'),
            quantity: JsonParsers.intVal(line['quantity'], 1),
            unavailable: JsonParsers.boolVal(line['unavailable']),
            repriced: JsonParsers.boolVal(line['repriced']),
            imageHint: JsonParsers.nullableStr(line['imageHint']) ?? 'table',
            salesMode: JsonParsers.nullableStr(line['salesMode']) ?? 'fixed_price',
            availableQuantity:
                JsonParsers.nullableInt(line['availableQuantity']) ??
                JsonParsers.nullableInt(line['available_quantity']) ??
                JsonParsers.nullableInt(line['availableQty']) ??
                JsonParsers.nullableInt(line['available_qty']) ??
                JsonParsers.nullableInt(line['stock']) ??
                JsonParsers.nullableInt(line['stockQuantity']) ??
                JsonParsers.nullableInt(line['stock_quantity']) ??
                JsonParsers.nullableInt(line['stockQty']) ??
                JsonParsers.nullableInt(line['stock_qty']) ??
                JsonParsers.nullableInt(line['maxQuantity']) ??
                JsonParsers.nullableInt(line['max_quantity']),
          ),
        )
        .toList(growable: false);
    final paymentMap = json['payment'] as Map<String, dynamic>?;
    final payment = paymentMap == null
        ? const CartPaymentOptions()
        : CartPaymentOptions(
            online: JsonParsers.boolVal(paymentMap['online'], true),
            cod: JsonParsers.boolVal(paymentMap['cod'], true),
          );
    return ShoppingCart(
      id: JsonParsers.str(json['id']),
      lines: lines,
      totalMinor: JsonParsers.intVal(json['totalMinor']),
      currency: JsonParsers.str(json['currency'], 'INR'),
      version: JsonParsers.intVal(json['version'], 1),
      deliveryMinor: JsonParsers.nullableInt(json['deliveryMinor']),
      payment: payment,
    );
  }
}
