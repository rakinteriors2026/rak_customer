class QuotationLineItem {
  const QuotationLineItem({
    required this.itemId,
    required this.itemCode,
    required this.description,
    required this.quantity,
    required this.unitAmount,
    required this.lineAmount,
    this.roomName,
    this.uomText,
  });

  final String itemId;
  final String itemCode;
  final String description;
  final String quantity;
  final String unitAmount;
  final String lineAmount;
  final String? roomName;
  final String? uomText;
}

class EnquiryQuotation {
  const EnquiryQuotation({
    required this.quatationId,
    required this.invoiceNum,
    required this.reference,
    required this.customerName,
    required this.customerId,
    required this.date,
    required this.dueDate,
    required this.currencyCode,
    required this.subTotal,
    required this.tax,
    required this.total,
    required this.paidAmount,
    required this.dueAmount,
    required this.discountPercent,
    required this.isFinal,
    required this.status,
    this.mailid,
    this.mobile1,
    this.quotationFile,
    this.isCustomerApproved = false,
    this.lineItems = const [],
  });

  final String quatationId;
  final String invoiceNum;
  final String reference;
  final String customerName;
  final String customerId;
  final String? mailid;
  final String? mobile1;
  final String date;
  final String dueDate;
  final String currencyCode;
  final String subTotal;
  final String tax;
  final String total;
  final String paidAmount;
  final String dueAmount;
  final String discountPercent;
  final bool isFinal;
  final String status;
  final String? quotationFile;
  final bool isCustomerApproved;
  final List<QuotationLineItem> lineItems;
}
