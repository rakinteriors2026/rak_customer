import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/cart/domain/entities/delivery_address.dart';
import 'package:rak_customer/features/cart/domain/entities/razorpay_order.dart';
import 'package:rak_customer/features/cart/domain/entities/shop_order.dart';
import 'package:rak_customer/features/cart/domain/repositories/checkout_repository.dart';

class CheckoutRemoteRepositoryImpl implements CheckoutRepository, SessionScoped {
  CheckoutRemoteRepositoryImpl(this._api);

  final ApiClient _api;
  final Map<String, DeliveryAddress?> _addressCache = {};
  final Set<String> _addressLoaded = {};
  final Map<String, Future<Result<DeliveryAddress?>>> _addressInFlight = {};

  @override
  Future<void> clearSession() async {
    _addressCache.clear();
    _addressLoaded.clear();
  }

  @override
  Future<Result<DeliveryAddress?>> getAddress({required String accountId}) {
    if (_addressLoaded.contains(accountId)) {
      return Future.value(Success(_addressCache[accountId]));
    }
    return _addressInFlight.putIfAbsent(accountId, () async {
      try {
        final raw = await _api.get(
          'get-delivery-address',
          auth: ApiAuthMode.required,
        );
        final address = raw == null
            ? null
            : _parseAddress(raw as Map<String, dynamic>);
        _addressCache[accountId] = address;
        _addressLoaded.add(accountId);
        return Success(address);
      } on Failure catch (failure) {
        return Err(failure);
      } catch (_) {
        return const Err(UnknownFailure());
      } finally {
        _addressInFlight.remove(accountId);
      }
    });
  }

  @override
  Future<Result<DeliveryAddress>> saveAddress({
    required String accountId,
    required String fullName,
    required String mobile,
    required String line,
    required String postcode,
  }) async {
    try {
      final raw = await _api.put(
        'save-delivery-address',
        auth: ApiAuthMode.required,
        body: {
          'fullName': fullName,
          'mobile': mobile,
          'line': line,
          'postcode': postcode,
        },
      );
      final address = _parseAddress(raw as Map<String, dynamic>);
      _addressCache[accountId] = address;
      _addressLoaded.add(accountId);
      return Success(address);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ShopOrder>> placeOrder({required String accountId}) async {
    try {
      final raw = await _api.post('place-order', auth: ApiAuthMode.required);
      return Success(_parseOrder(raw as Map<String, dynamic>));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<RazorpayOrder>> createRazorpayOrder({
    required String accountId,
  }) async {
    try {
      final raw = await _api.post(
        'create-razorpay-order',
        auth: ApiAuthMode.required,
      );
      final json = raw as Map<String, dynamic>;
      return Success(
        RazorpayOrder(
          orderId: JsonParsers.nullableStr(json['orderId']) ??
              JsonParsers.str(json['order_id']),
          amountMinor: JsonParsers.nullableInt(json['amountMinor']) ??
              JsonParsers.intVal(json['amount']),
          currency: JsonParsers.str(json['currency'], 'INR'),
          receipt: JsonParsers.nullableStr(json['receipt']),
          keyId: JsonParsers.nullableStr(json['keyId']) ??
              JsonParsers.nullableStr(json['key_id']),
        ),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ShopOrder>> verifyRazorpayPayment({
    required String accountId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
  }) async {
    try {
      final raw = await _api.post(
        'verify-razorpay-payment',
        auth: ApiAuthMode.required,
        body: {
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_order_id': razorpayOrderId,
          'razorpay_signature': razorpaySignature,
        },
      );
      return Success(_parseOrder(raw as Map<String, dynamic>));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ShopOrder>> getOrder({
    required String accountId,
    required String orderId,
  }) async {
    try {
      final raw = await _api.get(
        'get-order-detail',
        auth: ApiAuthMode.required,
        query: {'orderId': orderId},
      );
      return Success(_parseOrder(raw as Map<String, dynamic>));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<List<ShopOrder>>> listOrders({required String accountId}) async {
    try {
      final raw = await _api.get('get-orders', auth: ApiAuthMode.required);
      final data = raw as Map<String, dynamic>;
      final items = JsonParsers.mapList(data['items']);
      return Success(items.map(_parseOrder).toList(growable: false));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ShopOrder>> updateStatus({
    required String accountId,
    required String orderId,
    required String status,
    String? reason,
  }) async {
    final isCancel = status == 'cancellation_requested';
    final isReturn = status == 'return_requested';
    if (!isCancel && !isReturn) {
      return const Err(
        ServiceUnavailableFailure(
          'Order status changes are handled by RAK support.',
        ),
      );
    }
    final trimmedReason = reason?.trim();
    final effectiveReason = (trimmedReason != null && trimmedReason.isNotEmpty)
        ? trimmedReason
        : (isCancel ? 'Ordered by mistake' : 'Changed my mind');
    try {
      final raw = await _api.post(
        isCancel ? 'request-order-cancellation' : 'request-order-return',
        auth: ApiAuthMode.required,
        body: {
          'orderId': orderId,
          'reason': effectiveReason,
        },
      );
      return Success(_parseOrder(raw as Map<String, dynamic>));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  DeliveryAddress _parseAddress(Map<String, dynamic> json) {
    return DeliveryAddress(
      fullName: JsonParsers.str(json['fullName']),
      mobile: JsonParsers.str(json['mobile']),
      line: JsonParsers.str(json['line']),
      postcode: JsonParsers.str(json['postcode']),
    );
  }

  ShopOrder _parseOrder(Map<String, dynamic> json) {
    final addressMap = json['address'] as Map<String, dynamic>? ?? const {};
    final lines = JsonParsers.mapList(json['lines'])
        .map(
          (line) => ShopOrderLine(
            id: JsonParsers.str(line['id']),
            productId: JsonParsers.str(line['productId']),
            name: JsonParsers.str(line['name']),
            imageHint: JsonParsers.nullableStr(line['imageHint']) ?? 'table',
            unitPriceMinor: JsonParsers.intVal(line['unitPriceMinor']),
            currency: JsonParsers.str(line['currency'], 'INR'),
            quantity: JsonParsers.intVal(line['quantity'], 1),
          ),
        )
        .toList(growable: false);
    return ShopOrder(
      id: JsonParsers.str(json['id']),
      accountId: JsonParsers.str(json['accountId']),
      status: JsonParsers.str(json['status'], 'confirmed'),
      address: _parseAddress(addressMap),
      lines: lines,
      totalMinor: JsonParsers.intVal(json['totalMinor']),
      currency: JsonParsers.str(json['currency'], 'INR'),
      createdAt: JsonParsers.dateTime(json['createdAt']),
    );
  }
}
