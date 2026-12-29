import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';

class AccountLinkItem {
  const AccountLinkItem({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;
}

class AccountLinkSection extends StatelessWidget {
  const AccountLinkSection({super.key, this.heading, required this.items});

  final String? heading;
  final List<AccountLinkItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (heading != null) ...[
          Padding(
            padding: EdgeInsets.only(left: context.s(2), bottom: context.s(8)),
            child: FigText(
              heading!,
              style: AppText.caption2.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
              color: AppColors.muted,
            ),
          ),
        ],
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.s(16)),
            side: const BorderSide(color: AppColors.line),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.line),
                AccountQuietLink(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class AccountQuietLink extends StatelessWidget {
  const AccountQuietLink({super.key, required this.item});

  final AccountLinkItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.s(14),
          vertical: context.s(13),
        ),
        child: Row(
          children: [
            Container(
              width: context.s(32),
              height: context.s(32),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(context.s(9)),
              ),
              child: Icon(
                item.icon,
                size: context.s(16),
                color: AppColors.brass,
              ),
            ),
            SizedBox(width: context.s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText(
                    item.title,
                    style: AppText.caption.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                    color: AppColors.ink,
                  ),
                  SizedBox(height: context.s(1.5)),
                  FigText(
                    item.detail,
                    style: AppText.caption2.copyWith(fontSize: 10.5),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: context.s(13),
              color: AppColors.subtle,
            ),
          ],
        ),
      ),
    );
  }
}

class AccountTextAction extends StatelessWidget {
  const AccountTextAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? AppColors.ink;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.s(14),
          vertical: context.s(13),
        ),
        child: Row(
          children: [
            Icon(icon, size: context.s(16), color: ink),
            SizedBox(width: context.s(12)),
            Expanded(
              child: FigText(
                label,
                style: AppText.caption.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
                color: ink,
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: context.s(13),
              color: AppColors.subtle,
            ),
          ],
        ),
      ),
    );
  }
}
