class RazorpayOrder {
  const RazorpayOrder({
    required this.orderId,
    required this.amountMinor,
    required this.currency,
    this.receipt,
    this.keyId,
  });

  final String orderId;
  final int amountMinor;
  final String currency;
  final String? receipt;
  final String? keyId;
}
