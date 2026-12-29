import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/config/api_config.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/features/cart/data/datasources/pending_payment_storage.dart';
import 'package:rak_customer/features/cart/domain/entities/shop_order.dart';
import 'package:rak_customer/features/cart/domain/usecases/create_razorpay_order.dart';
import 'package:rak_customer/features/cart/domain/usecases/place_order.dart';
import 'package:rak_customer/features/cart/domain/usecases/verify_razorpay_payment.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

sealed class RazorpayCheckoutState {
  const RazorpayCheckoutState();
}

class RazorpayCheckoutIdle extends RazorpayCheckoutState {
  const RazorpayCheckoutIdle();
}

class RazorpayCheckoutInProgress extends RazorpayCheckoutState {
  const RazorpayCheckoutInProgress(this.label);
  final String label;
}

class RazorpayCheckoutSuccess extends RazorpayCheckoutState {
  const RazorpayCheckoutSuccess(this.order);
  final ShopOrder order;
}

class RazorpayCheckoutPendingVerification extends RazorpayCheckoutState {
  const RazorpayCheckoutPendingVerification(this.message, {this.paymentId});
  final String message;
  final String? paymentId;
}

class RazorpayCheckoutOnlineUnavailable extends RazorpayCheckoutState {
  const RazorpayCheckoutOnlineUnavailable(this.message);
  final String message;
}

class RazorpayCheckoutCancelled extends RazorpayCheckoutState {
  const RazorpayCheckoutCancelled();
}

class RazorpayCheckoutExternalWallet extends RazorpayCheckoutState {
  const RazorpayCheckoutExternalWallet(this.walletName);
  final String walletName;
}

class RazorpayCheckoutFailed extends RazorpayCheckoutState {
  const RazorpayCheckoutFailed(this.message, {this.paymentId});
  final String message;
  final String? paymentId;
}

class RazorpayCheckoutCubit extends Cubit<RazorpayCheckoutState> {
  RazorpayCheckoutCubit({
    required CreateRazorpayOrder createRazorpayOrder,
    required VerifyRazorpayPayment verifyRazorpayPayment,
    required PlaceOrder fallbackPlaceOrder,
    required this.accountId,
    PendingPaymentStorage? pendingStorage,
    Razorpay? razorpay,
  }) : _createRazorpayOrder = createRazorpayOrder,
       _verifyRazorpayPayment = verifyRazorpayPayment,
       _fallbackPlaceOrder = fallbackPlaceOrder,
       _pendingStorage = pendingStorage ?? PendingPaymentStorage(),
       _razorpay = razorpay ?? Razorpay(),
       super(const RazorpayCheckoutIdle()) {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  final CreateRazorpayOrder _createRazorpayOrder;
  final VerifyRazorpayPayment _verifyRazorpayPayment;
  final PlaceOrder _fallbackPlaceOrder;
  final PendingPaymentStorage _pendingStorage;
  final String accountId;
  final Razorpay _razorpay;

  bool _isBusy = false;

  /// Checks if a previous Razorpay payment succeeded on the client but failed
  /// verification (e.g. network drop or 500/503). If present, retries verify.
  Future<bool> retryPendingVerification() async {
    if (_isBusy) return false;
    final pending = await _pendingStorage.read(accountId: accountId);
    if (pending == null) return false;
    _isBusy = true;
    await _verifyAndEmit(pending);
    return true;
  }

  Future<void> startCheckout({
    required String description,
    required String contact,
    String? email,
  }) async {
    if (_isBusy) return;
    _isBusy = true;

    // Never charge the customer twice if a previous payment proof is waiting
    // for server verification.
    final pending = await _pendingStorage.read(accountId: accountId);
    if (pending != null) {
      await _verifyAndEmit(pending);
      return;
    }

    emit(const RazorpayCheckoutInProgress('Preparing payment…'));

    final orderResult = await _createRazorpayOrder(accountId: accountId);
    await orderResult.fold(
      onFailure: (failure) async {
        _isBusy = false;
        if (failure.code == 'payment_unavailable') {
          emit(RazorpayCheckoutOnlineUnavailable(failure.message));
        } else {
          emit(RazorpayCheckoutFailed(failure.message));
        }
      },
      onSuccess: (rzpOrder) async {
        final keyId = (rzpOrder.keyId != null && rzpOrder.keyId!.isNotEmpty)
            ? rzpOrder.keyId!
            : ApiConfig.razorpayKeyId;

        if (keyId.isEmpty) {
          if (!ApiConfig.useRemoteApi) {
            final direct = await _fallbackPlaceOrder(accountId: accountId);
            _isBusy = false;
            if (isClosed) return;
            direct.fold(
              onSuccess: (order) => emit(RazorpayCheckoutSuccess(order)),
              onFailure: (failure) =>
                  emit(RazorpayCheckoutFailed(failure.message)),
            );
            return;
          }
          _isBusy = false;
          if (!isClosed) {
            emit(
              const RazorpayCheckoutOnlineUnavailable(
                'Online payment is temporarily unavailable.',
              ),
            );
          }
          return;
        }

        emit(const RazorpayCheckoutInProgress('Opening Razorpay…'));
        final trimmedDescription = description.trim();
        final safeDescription = trimmedDescription.isEmpty
            ? 'RAK Interiors order'
            : trimmedDescription.length > 255
            ? '${trimmedDescription.substring(0, 252)}…'
            : trimmedDescription;
        try {
          _razorpay.open({
            'key': keyId,
            'order_id': rzpOrder.orderId,
            'amount': rzpOrder.amountMinor,
            'currency': rzpOrder.currency,
            'name': 'RAK Interiors',
            'description': safeDescription,
            'prefill': {
              'contact': contact,
              if (email != null && email.isNotEmpty) 'email': email,
            },
            'retry': {'enabled': true, 'max_count': 2},
          });
        } catch (e) {
          _isBusy = false;
          if (!isClosed) {
            emit(const RazorpayCheckoutFailed('Could not open Razorpay.'));
          }
        }
      },
    );
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    if (isClosed) return;
    final payment = PendingRazorpayPayment(
      accountId: accountId,
      paymentId: response.paymentId ?? '',
      orderId: response.orderId ?? '',
      signature: response.signature ?? '',
    );
    // Persist BEFORE calling verify-razorpay-payment so a paid order is never
    // lost if the app is killed or the network drops.
    await _pendingStorage.save(payment);
    await _verifyAndEmit(payment);
  }

  Future<void> _verifyAndEmit(PendingRazorpayPayment payment) async {
    emit(const RazorpayCheckoutInProgress('Verifying payment…'));
    final result = await _verifyRazorpayPayment(
      accountId: accountId,
      razorpayPaymentId: payment.paymentId,
      razorpayOrderId: payment.orderId,
      razorpaySignature: payment.signature,
    );
    _isBusy = false;
    if (isClosed) return;
    await result.fold(
      onSuccess: (order) async {
        await _pendingStorage.clear();
        emit(RazorpayCheckoutSuccess(order));
      },
      onFailure: (failure) async {
        if (failure is NetworkFailure || failure is ServiceUnavailableFailure) {
          // Keep saved values so the user can safely retry verification later.
          emit(
            RazorpayCheckoutPendingVerification(
              'Payment received (${payment.paymentId}). Waiting for server confirmation — do not pay again.',
              paymentId: payment.paymentId,
            ),
          );
        } else if (failure is ValidationFailure ||
            failure is NotFoundFailure) {
          // Do not mark as paid; clear proof and show payment ID for support.
          await _pendingStorage.clear();
          emit(
            RazorpayCheckoutFailed(
              '${failure.message} Reference ID: ${payment.paymentId}',
              paymentId: payment.paymentId,
            ),
          );
        } else {
          emit(
            RazorpayCheckoutFailed(
              failure.message,
              paymentId: payment.paymentId,
            ),
          );
        }
      },
    );
  }

  void _onPaymentError(PaymentFailureResponse response) {
    _isBusy = false;
    if (isClosed) return;
    if (response.code == Razorpay.PAYMENT_CANCELLED) {
      emit(const RazorpayCheckoutCancelled());
      return;
    }
    final msg = (response.message != null && response.message!.trim().isNotEmpty)
        ? response.message!.trim()
        : 'Payment could not be completed.';
    emit(RazorpayCheckoutFailed(msg));
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    if (isClosed) return;
    final name = response.walletName ?? 'external wallet';
    emit(RazorpayCheckoutExternalWallet(name));
  }

  @override
  Future<void> close() {
    _razorpay.clear();
    return super.close();
  }
}
