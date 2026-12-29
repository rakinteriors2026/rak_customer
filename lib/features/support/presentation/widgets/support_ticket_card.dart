import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/support/domain/entities/support_query.dart';
import 'package:rak_customer/shared/formatters/date_formatter.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';

class SupportTicketCard extends StatelessWidget {
  const SupportTicketCard({
    super.key,
    required this.query,
    required this.onTap,
  });

  final SupportQuery query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isClosed = query.status.toLowerCase() == 'closed';
    final isReplied = query.status.toLowerCase() == 'replied';
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.s(16)),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.s(16)),
        child: Padding(
          padding: EdgeInsets.all(context.s(14)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.s(8),
                            vertical: context.s(3),
                          ),
                          decoration: BoxDecoration(
                            color: isReplied
                                ? AppColors.successBg
                                : isClosed
                                ? AppColors.soft
                                : AppColors.soft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FigText(
                            query.statusLabel,
                            style: AppText.caption2.copyWith(
                              fontSize: 9.5,
                              color: isReplied
                                  ? AppColors.success
                                  : isClosed
                                  ? AppColors.muted
                                  : AppColors.brass,
                              fontWeight: FontWeight.w700,
                            ),
                            color: isReplied
                                ? AppColors.success
                                : isClosed
                                ? AppColors.muted
                                : AppColors.brass,
                          ),
                        ),
                        SizedBox(width: context.s(8)),
                        FigText(
                          DateFormatter.displayShort(query.createdAt),
                          style: AppText.caption2.copyWith(fontSize: 10.5),
                          color: AppColors.subtle,
                        ),
                      ],
                    ),
                    SizedBox(height: context.s(8)),
                    FigText(
                      query.subject,
                      style: AppText.caption.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                      color: AppColors.ink,
                    ),
                    if (query.message.isNotEmpty) ...[
                      SizedBox(height: context.s(2)),
                      FigText(
                        query.message,
                        style: AppText.caption2.copyWith(fontSize: 11.5),
                        color: AppColors.muted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: context.s(8)),
              Icon(
                CupertinoIcons.chevron_right,
                size: context.s(14),
                color: AppColors.subtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration supportLineDecoration(
  BuildContext context, {
  required String hint,
}) {
  const idle = UnderlineInputBorder(borderSide: BorderSide(color: AppColors.line));
  const focus = UnderlineInputBorder(borderSide: BorderSide(color: AppColors.ink));
  return InputDecoration(
    filled: false,
    isDense: true,
    hintText: hint,
    hintStyle: AppText.body.fig(context).copyWith(color: AppColors.muted),
    contentPadding: EdgeInsets.symmetric(vertical: context.s(12)),
    border: idle,
    enabledBorder: idle,
    focusedBorder: focus,
    disabledBorder: idle,
  );
}
