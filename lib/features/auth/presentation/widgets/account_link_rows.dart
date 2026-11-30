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
          FigText(heading!, style: AppText.caption),
          SizedBox(height: context.s(8)),
        ],
        const Divider(height: 1, color: AppColors.line),
        for (final item in items) ...[
          AccountQuietLink(item: item),
          const Divider(height: 1, color: AppColors.line),
        ],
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
        padding: EdgeInsets.symmetric(vertical: context.s(16)),
        child: Row(
          children: [
            Icon(item.icon, size: context.s(18), color: AppColors.ink),
            SizedBox(width: context.s(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText(
                    item.title,
                    style: AppText.label.copyWith(fontSize: 13),
                  ),
                  SizedBox(height: context.s(2)),
                  FigText(
                    item.detail,
                    style: AppText.caption.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: context.s(14),
              color: AppColors.muted,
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
        padding: EdgeInsets.symmetric(vertical: context.s(14)),
        child: Row(
          children: [
            Icon(icon, size: context.s(18), color: ink),
            SizedBox(width: context.s(14)),
            FigText(
              label,
              style: AppText.label.copyWith(fontSize: 13),
              color: ink,
            ),
          ],
        ),
      ),
    );
  }
}
