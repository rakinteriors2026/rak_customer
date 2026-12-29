import 'package:flutter/cupertino.dart';
import 'package:rak_customer/core/domain/entities/money.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/entities/product_enquiry.dart';
import 'package:rak_customer/shared/formatters/date_formatter.dart';
import 'package:rak_customer/shared/formatters/money_formatter.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_photo.dart';

class EnquiryStatusHeader extends StatelessWidget {
  const EnquiryStatusHeader({super.key, required this.enquiry});
  final ProductEnquiry enquiry;

  @override
  Widget build(BuildContext context) {
    final status = enquiry.status.toLowerCase();
    final isAccepted = status == 'accepted';
    final isDeclined = status == 'declined';
    final bg = isAccepted
        ? AppColors.successBg
        : isDeclined
        ? AppColors.error.withValues(alpha: 0.10)
        : AppColors.soft;
    final fg = isAccepted
        ? AppColors.success
        : isDeclined
        ? AppColors.error
        : AppColors.brass;

    if (enquiry.productImage != null && enquiry.productImage!.isNotEmpty) {
      return Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(context.s(18)),
              border: Border.all(color: AppColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: RakPhoto(
              asset: enquiry.productImage!,
              height: 196,
              radius: 0,
            ),
          ),
          Positioned(
            top: context.s(12),
            left: context.s(12),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: context.s(10), vertical: context.s(4)),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
              child: Text(
                enquiry.statusLabel.toUpperCase(),
                style: AppText.caption2.copyWith(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: fg),
              ),
            ),
          ),
        ],
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: context.s(11), vertical: context.s(4.5)),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(
          'Status · ${enquiry.statusLabel}',
          style: AppText.caption2.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
        ),
      ),
    );
  }
}

class EnquiryQuoteAmountCard extends StatelessWidget {
  const EnquiryQuoteAmountCard({super.key, required this.enquiry});
  final ProductEnquiry enquiry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(context.s(18)),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2D2722), Color(0xFF1C1917)],
      ),
      borderRadius: BorderRadius.circular(context.s(18)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: context.s(9), vertical: context.s(3.5)),
          decoration: BoxDecoration(color: AppColors.brass, borderRadius: BorderRadius.circular(999)),
          child: Text(
            'QUOTED AMOUNT',
            style: AppText.caption2.copyWith(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: AppColors.white),
          ),
        ),
        SizedBox(height: context.s(10)),
        FigText(
          MoneyFormatter.format(Money(minorUnits: enquiry.quotedAmountMinor!, currency: enquiry.currency)),
          style: AppText.heading.copyWith(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.white),
          color: AppColors.white,
        ),
        SizedBox(height: context.s(6)),
        FigText(
          enquiry.quoteNotes ?? 'Review the quoted amount and respond below.',
          style: AppText.caption2.copyWith(fontSize: 11.5, height: 1.4),
          color: AppColors.white.withValues(alpha: 0.78),
        ),
      ],
    ),
  );
}

class EnquirySectionCard extends StatelessWidget {
  const EnquirySectionCard({super.key, required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.s(15)),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(context.s(16)),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: context.s(32),
          height: context.s(32),
          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(context.s(9))),
          child: Icon(icon, size: context.s(16), color: AppColors.brass),
        ),
        SizedBox(width: context.s(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
              SizedBox(height: context.s(4)),
              Text(body, style: AppText.caption2.copyWith(fontSize: 12, height: 1.45, color: AppColors.muted)),
            ],
          ),
        ),
      ],
    ),
  );
}

class EnquiryDatesCard extends StatelessWidget {
  const EnquiryDatesCard({super.key, required this.enquiry});
  final ProductEnquiry enquiry;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: context.s(14), vertical: context.s(12)),
    decoration: BoxDecoration(
      color: AppColors.soft.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(context.s(12)),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(CupertinoIcons.calendar, size: context.s(13), color: AppColors.brass),
            SizedBox(width: context.s(8)),
            FigText('Sent ${DateFormatter.displayDate(enquiry.createdAt)}', style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted),
          ],
        ),
        if (enquiry.respondedAt != null) ...[
          SizedBox(height: context.s(6)),
          Row(
            children: [
              Icon(CupertinoIcons.checkmark_circle, size: context.s(13), color: AppColors.success),
              SizedBox(width: context.s(8)),
              FigText('Responded ${DateFormatter.displayDate(enquiry.respondedAt!)}', style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted),
            ],
          ),
        ],
      ],
    ),
  );
}
