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
    return _inFlightGetCart.putIfAbsent(key, () async {
      try {
        final raw = await _api.get(
          'get-cart',
          auth: ApiAuthMode.optional,
          query: accountId == null ? {'cartId': _guestCartId} : const {},
        );
        return Success(
          _publish(accountId, _parseCart(raw as Map<String, dynamic>)),
        );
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
      return Success(
        _publish(accountId, _parseCart(raw as Map<String, dynamic>)),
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
      return Success(
        _publish(accountId, _parseCart(raw as Map<String, dynamic>)),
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
    return ShoppingCart(
      id: JsonParsers.str(json['id']),
      lines: lines,
      totalMinor: JsonParsers.intVal(json['totalMinor']),
      currency: JsonParsers.str(json['currency'], 'INR'),
      version: JsonParsers.intVal(json['version'], 1),
    );
  }
}
