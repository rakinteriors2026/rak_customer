class ProductEnquiry {
  const ProductEnquiry({
    required this.id,
    required this.message,
    required this.createdAt,
    this.accountId,
    this.productId,
    this.productName,
    this.productImage,
    this.status = 'submitted',
    this.quotedAmountMinor,
    this.currency = 'INR',
    this.quoteNotes,
    this.customerNotes,
    this.respondedAt,
  });

  static const knownStatuses = {
    'pending',
    'submitted',
    'contacted',
    'quote_prepared',
    'quoted',
    'accepted',
    'declined',
    'closed',
  };

  final String id;
  final String message;
  final DateTime createdAt;
  final String? accountId;
  final String? productId;
  final String? productName;
  final String? productImage;
  final String status;
  final int? quotedAmountMinor;
  final String currency;
  final String? quoteNotes;
  final String? customerNotes;
  final DateTime? respondedAt;

  bool get canRespond => status.toLowerCase() == 'quoted';

  String get statusLabel => switch (status.toLowerCase()) {
    'pending' => 'Pending',
    'submitted' => 'Submitted',
    'contacted' => 'Consultant contacted',
    'quote_prepared' || 'quoted' => 'Quoted',
    'accepted' => 'Accepted',
    'declined' => 'Declined',
    'closed' => 'Closed',
    _ => status,
  };

  String get summary {
    final line = message
        .split('\n')
        .map((item) => item.trim())
        .firstWhere((item) => item.isNotEmpty, orElse: () => message);
    return line;
  }

  String? get consultantNote => switch (status.toLowerCase()) {
    'contacted' => 'Your consultant has this enquiry and will be in touch.',
    'quoted' || 'quote_prepared' =>
      quoteNotes ?? 'A quotation is ready. Review the amount and respond below.',
    'accepted' => 'You accepted the quotation. This is still not a shop order.',
    'declined' =>
      'You declined the quotation. Send a new enquiry if the brief changes.',
    'closed' => 'This enquiry is closed.',
    _ => null,
  };
}
