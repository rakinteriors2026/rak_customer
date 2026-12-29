import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/cart/domain/entities/razorpay_order.dart';
import 'package:rak_customer/features/cart/domain/repositories/checkout_repository.dart';

class CreateRazorpayOrder {
  const CreateRazorpayOrder(this._repository);

  final CheckoutRepository _repository;

  Future<Result<RazorpayOrder>> call({required String accountId}) {
    if (accountId.trim().isEmpty) {
      return Future.value(const Err(UnauthorizedFailure()));
    }
    return _repository.createRazorpayOrder(accountId: accountId);
  }
}
