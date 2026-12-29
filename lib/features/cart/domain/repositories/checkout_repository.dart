import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/cart/domain/entities/delivery_address.dart';
import 'package:rak_customer/features/cart/domain/entities/razorpay_order.dart';
import 'package:rak_customer/features/cart/domain/entities/shop_order.dart';

abstract class CheckoutRepository {
  Future<Result<DeliveryAddress?>> getAddress({required String accountId});

  Future<Result<DeliveryAddress>> saveAddress({
    required String accountId,
    required String fullName,
    required String mobile,
    required String line,
    required String postcode,
  });

  Future<Result<ShopOrder>> placeOrder({required String accountId});

  Future<Result<RazorpayOrder>> createRazorpayOrder({
    required String accountId,
  });

  Future<Result<ShopOrder>> verifyRazorpayPayment({
    required String accountId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
  });

  Future<Result<ShopOrder>> getOrder({
    required String accountId,
    required String orderId,
  });

  Future<Result<List<ShopOrder>>> listOrders({required String accountId});

  Future<Result<ShopOrder>> updateStatus({
    required String accountId,
    required String orderId,
    required String status,
    String? reason,
  });
}
