class CartLine {
  const CartLine({
    required this.id,
    required this.productId,
    required this.name,
    required this.unitPriceMinor,
    required this.currency,
    required this.quantity,
    required this.unavailable,
    required this.repriced,
    this.imageHint = 'placeholder',
    this.salesMode = 'fixed_price',
    this.availableQuantity,
  });

  final String id;
  final String productId;
  final String name;
  final int unitPriceMinor;
  final String currency;
  final int quantity;
  final bool unavailable;
  final bool repriced;
  final String imageHint;
  final String salesMode;
  final int? availableQuantity;

  String? get fulfilmentNote => switch (salesMode) {
    'made_to_order' => 'Made to order · about 6–8 weeks',
    'fixed_price' => 'Ready-made · about 5–7 days',
    _ => null,
  };

  CartLine copyWith({bool? unavailable}) {
    return CartLine(
      id: id,
      productId: productId,
      name: name,
      unitPriceMinor: unitPriceMinor,
      currency: currency,
      quantity: quantity,
      unavailable: unavailable ?? this.unavailable,
      repriced: repriced,
      imageHint: imageHint,
      salesMode: salesMode,
      availableQuantity: availableQuantity,
    );
  }
}

class CartPaymentOptions {
  const CartPaymentOptions({
    this.online = true,
    this.cod = true,
  });

  final bool online;
  final bool cod;
}

class ShoppingCart {
  const ShoppingCart({
    required this.id,
    required this.lines,
    required this.totalMinor,
    required this.currency,
    required this.version,
    this.deliveryMinor,
    this.payment = const CartPaymentOptions(),
  });

  final String id;
  final List<CartLine> lines;
  final int totalMinor;
  final String currency;
  final int version;
  final int? deliveryMinor;
  final CartPaymentOptions payment;

  int get effectiveDeliveryMinor => deliveryMinor ?? 0;

  int get payableMinor => totalMinor + effectiveDeliveryMinor;

  bool get isEmpty => lines.isEmpty;

  bool get hasUnavailableLine => lines.any((line) => line.unavailable);

  bool get hasRepricedLine => lines.any((line) => line.repriced);

  bool get hasMixedFulfilment =>
      lines.any((line) => line.salesMode == 'fixed_price') &&
      lines.any((line) => line.salesMode == 'made_to_order');

  ShoppingCart copyWith({
    List<CartLine>? lines,
    int? deliveryMinor,
    CartPaymentOptions? payment,
  }) {
    return ShoppingCart(
      id: id,
      lines: lines ?? this.lines,
      totalMinor: totalMinor,
      currency: currency,
      version: version,
      deliveryMinor: deliveryMinor ?? this.deliveryMinor,
      payment: payment ?? this.payment,
    );
  }
}
