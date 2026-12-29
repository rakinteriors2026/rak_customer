import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PendingRazorpayPayment {
  const PendingRazorpayPayment({
    required this.accountId,
    required this.paymentId,
    required this.orderId,
    required this.signature,
  });

  final String accountId;
  final String paymentId;
  final String orderId;
  final String signature;
}

/// Persists the 3 Razorpay callback values on-device before calling
/// `verify-razorpay-payment` so a paid order is never lost on network failure.
class PendingPaymentStorage {
  PendingPaymentStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accountId = 'razorpay.pending.account_id';
  static const _paymentId = 'razorpay.pending.payment_id';
  static const _orderId = 'razorpay.pending.order_id';
  static const _signature = 'razorpay.pending.signature';

  final FlutterSecureStorage _storage;

  Future<void> save(PendingRazorpayPayment payment) async {
    await _storage.write(key: _accountId, value: payment.accountId);
    await _storage.write(key: _paymentId, value: payment.paymentId);
    await _storage.write(key: _orderId, value: payment.orderId);
    await _storage.write(key: _signature, value: payment.signature);
  }

  Future<PendingRazorpayPayment?> read({String? accountId}) async {
    final storedAccountId = await _storage.read(key: _accountId);
    final paymentId = await _storage.read(key: _paymentId);
    final orderId = await _storage.read(key: _orderId);
    final signature = await _storage.read(key: _signature);
    if (storedAccountId == null ||
        paymentId == null ||
        orderId == null ||
        signature == null ||
        paymentId.isEmpty ||
        orderId.isEmpty ||
        signature.isEmpty) {
      return null;
    }
    if (accountId != null && storedAccountId != accountId) {
      return null;
    }
    return PendingRazorpayPayment(
      accountId: storedAccountId,
      paymentId: paymentId,
      orderId: orderId,
      signature: signature,
    );
  }

  Future<void> clear() async {
    await _storage.delete(key: _accountId);
    await _storage.delete(key: _paymentId);
    await _storage.delete(key: _orderId);
    await _storage.delete(key: _signature);
  }
}
