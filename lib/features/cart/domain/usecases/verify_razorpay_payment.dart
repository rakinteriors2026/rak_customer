import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/cart/domain/entities/shop_order.dart';
import 'package:rak_customer/features/cart/domain/repositories/checkout_repository.dart';

class VerifyRazorpayPayment {
  const VerifyRazorpayPayment(this._repository);

  final CheckoutRepository _repository;

  Future<Result<ShopOrder>> call({
    required String accountId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
  }) {
    if (accountId.trim().isEmpty) {
      return Future.value(const Err(UnauthorizedFailure()));
    }
    if (razorpayPaymentId.trim().isEmpty ||
        razorpayOrderId.trim().isEmpty ||
        razorpaySignature.trim().isEmpty) {
      return Future.value(
        const Err(ValidationFailure('Missing payment verification details.')),
      );
    }
    return _repository.verifyRazorpayPayment(
      accountId: accountId,
      razorpayPaymentId: razorpayPaymentId,
      razorpayOrderId: razorpayOrderId,
      razorpaySignature: razorpaySignature,
    );
  }
}
