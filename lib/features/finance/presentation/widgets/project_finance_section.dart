import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/finance/domain/entities/project_finance.dart';
import 'package:rak_customer/features/finance/domain/usecases/get_project_finance.dart';
import 'package:rak_customer/features/finance/presentation/cubit/finance_cubit.dart';
import 'package:rak_customer/shared/formatters/date_formatter.dart';
import 'package:rak_customer/shared/formatters/money_formatter.dart';
import 'package:rak_customer/shared/widgets/app_empty_state.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';

class ProjectFinanceSection extends StatelessWidget {
  const ProjectFinanceSection({
    super.key,
    required this.accountId,
    required this.projectId,
    this.showHeading = true,
  });

  final String accountId;
  final String projectId;
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FinanceCubit(
        getProjectFinance: sl<GetProjectFinance>(),
        clock: sl<Clock>(),
        accountId: accountId,
        projectId: projectId,
      )..load(),
      child: _FinanceBody(showHeading: showHeading),
    );
  }
}

class _FinanceBody extends StatelessWidget {
  const _FinanceBody({required this.showHeading});
  final bool showHeading;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinanceCubit, FinanceState>(
      builder: (context, state) {
        if (!showHeading && state is FinanceEmpty) {
          return const AppEmptyState(
            title: 'Balance not yet available',
            message: 'Published payment figures from finance will appear here.',
            icon: Icons.account_balance_wallet_outlined,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeading) ...[
              Text('Payments', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
            ],
            switch (state) {
              FinanceLoading() => const ShimmerListSkeleton(itemCount: 4),
              FinanceEmpty() => const AppEmptyState(
                title: 'Balance not yet available',
                message:
                    'Published payment figures from finance will appear here.',
                icon: Icons.account_balance_wallet_outlined,
              ),
              FinanceError(:final message) => AppErrorState(
                message: message,
                onRetry: () => context.read<FinanceCubit>().load(),
              ),
              FinanceLoaded(:final finance, :final stale) => FinanceLedgerView(
                finance: finance,
                stale: stale,
              ),
            },
          ],
        );
      },
    );
  }
}

class FinanceLedgerView extends StatelessWidget {
  const FinanceLedgerView({
    super.key,
    required this.finance,
    required this.stale,
  });

  final ProjectFinance finance;
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final asOf = DateFormatter.displayDate(finance.asOf);
    final totalMinor = finance.totalContract.minorUnits;
    final paidRatio = totalMinor <= 0
        ? 0.0
        : (finance.netReceived.minorUnits / totalMinor).clamp(0.0, 1.0);
    final paidPct = (paidRatio * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2D2722), Color(0xFF1C1917), Color(0xFF14110F)],
            ),
            borderRadius: BorderRadius.circular(context.s(20)),
            border: Border.all(color: AppColors.brass.withValues(alpha: 0.28)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F1C1917),
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                top: -context.s(36),
                right: -context.s(36),
                child: Container(
                  width: context.s(130),
                  height: context.s(130),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.brass.withValues(alpha: 0.16),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(context.s(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.s(10),
                            vertical: context.s(4),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brass,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.creditcard_fill,
                                size: context.s(10),
                                color: AppColors.white,
                              ),
                              SizedBox(width: context.s(5)),
                              Text(
                                'DUE NOW',
                                style: AppText.caption2.copyWith(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: AppColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.s(8),
                            vertical: context.s(3.5),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FigText(
                            stale ? 'May be outdated' : 'As of $asOf',
                            style: AppText.caption2.copyWith(fontSize: 10),
                            color: stale
                                ? const Color(0xFFFCD34D)
                                : AppColors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.s(16)),
                    FigText(
                      MoneyFormatter.format(finance.amountCurrentlyDue),
                      style: AppText.heading.copyWith(
                        fontSize: 27,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.white,
                      ),
                      color: AppColors.white,
                    ),
                    SizedBox(height: context.s(16)),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                    SizedBox(height: context.s(12)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Contract paid',
                          style: AppText.caption2.copyWith(
                            fontSize: 11,
                            color: AppColors.white.withValues(alpha: 0.72),
                          ),
                        ),
                        Text(
                          '$paidPct%',
                          style: AppText.caption2.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFE7D5BA),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.s(7)),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: paidRatio,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        color: AppColors.brass,
                      ),
                    ),
                    SizedBox(height: context.s(11)),
                    FigText(
                      'Payments made outside the app appear here after finance publishes them.',
                      style: AppText.caption2.copyWith(
                        fontSize: 10.5,
                        height: 1.4,
                      ),
                      color: AppColors.white.withValues(alpha: 0.62),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.s(14)),
        Row(
          children: [
            Expanded(
              child: _FinanceStatCard(
                icon: CupertinoIcons.doc_text_fill,
                iconBg: AppColors.soft,
                iconColor: AppColors.brass,
                label: 'Contract value',
                value: MoneyFormatter.format(finance.totalContract),
              ),
            ),
            SizedBox(width: context.s(10)),
            Expanded(
              child: _FinanceStatCard(
                icon: CupertinoIcons.checkmark_circle_fill,
                iconBg: AppColors.successBg,
                iconColor: AppColors.success,
                label: 'Net received',
                value: MoneyFormatter.format(finance.netReceived),
              ),
            ),
          ],
        ),
        SizedBox(height: context.s(18)),
        FigText(
          'Breakdown',
          style: AppText.label.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          color: AppColors.ink,
        ),
        SizedBox(height: context.s(10)),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(context.s(16)),
            border: Border.all(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.s(16)),
            child: Column(
              children: [
                _MoneyLine(
                  label: 'Outstanding total',
                  value: MoneyFormatter.format(finance.outstandingTotal),
                  emphasis: true,
                ),
                const Divider(height: 1, color: AppColors.line),
                _MoneyLine(
                  label: 'Approved variations',
                  value: MoneyFormatter.format(finance.approvedVariations),
                ),
                if (finance.hasCredit) ...[
                  const Divider(height: 1, color: AppColors.line),
                  _MoneyLine(
                    label: 'Credit / overpayment',
                    value: MoneyFormatter.format(finance.creditOverpayment),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (finance.entries.isNotEmpty) ...[
          SizedBox(height: context.s(22)),
          FigText(
            'Ledger',
            style: AppText.label.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            color: AppColors.ink,
          ),
          SizedBox(height: context.s(10)),
          Container(
            padding: EdgeInsets.symmetric(horizontal: context.s(14)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(context.s(16)),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                for (var i = 0; i < finance.entries.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.line),
                  _MoneyLine(
                    label: finance.entries[i].description,
                    value: MoneyFormatter.format(finance.entries[i].amount),
                    caption:
                        '${finance.entries[i].isReversed ? 'Reversed' : 'Posted'} · ${DateFormatter.displayDate(finance.entries[i].postedAt)}',
                    muted: finance.entries[i].isReversed,
                    leadingIcon: finance.entries[i].isReversed
                        ? CupertinoIcons.arrow_uturn_left
                        : CupertinoIcons.arrow_down_left,
                    leadingBg: finance.entries[i].isReversed
                        ? AppColors.soft
                        : AppColors.successBg,
                    leadingColor: finance.entries[i].isReversed
                        ? AppColors.muted
                        : AppColors.success,
                  ),
                ],
              ],
            ),
          ),
        ],
        if (finance.dueSchedule.isNotEmpty) ...[
          SizedBox(height: context.s(22)),
          FigText(
            'Due schedule',
            style: AppText.label.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            color: AppColors.ink,
          ),
          SizedBox(height: context.s(10)),
          Container(
            padding: EdgeInsets.symmetric(horizontal: context.s(14)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(context.s(16)),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                for (var i = 0; i < finance.dueSchedule.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.line),
                  _MoneyLine(
                    label: finance.dueSchedule[i].label,
                    value: MoneyFormatter.format(finance.dueSchedule[i].amount),
                    caption:
                        'Due ${DateFormatter.displayDate(finance.dueSchedule[i].dueAt)}',
                    leadingIcon: CupertinoIcons.calendar,
                    leadingBg: AppColors.soft,
                    leadingColor: AppColors.brass,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FinanceStatCard extends StatelessWidget {
  const _FinanceStatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.s(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(context.s(14)),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: context.s(28),
            height: context.s(28),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(context.s(8)),
            ),
            child: Icon(icon, size: context.s(14), color: iconColor),
          ),
          SizedBox(height: context.s(10)),
          FigText(
            label,
            style: AppText.caption2.copyWith(fontSize: 10.5),
            color: AppColors.muted,
          ),
          SizedBox(height: context.s(2)),
          FigText(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            color: AppColors.ink,
          ),
        ],
      ),
    );
  }
}

class _MoneyLine extends StatelessWidget {
  const _MoneyLine({
    required this.label,
    required this.value,
    this.caption,
    this.muted = false,
    this.emphasis = false,
    this.leadingIcon,
    this.leadingBg,
    this.leadingColor,
  });

  final String label;
  final String value;
  final String? caption;
  final bool muted;
  final bool emphasis;
  final IconData? leadingIcon;
  final Color? leadingBg;
  final Color? leadingColor;

  @override
  Widget build(BuildContext context) {
    final color = muted ? AppColors.muted : AppColors.ink;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.s(13)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leadingIcon != null) ...[
            Container(
              width: context.s(30),
              height: context.s(30),
              decoration: BoxDecoration(
                color: leadingBg ?? AppColors.soft,
                borderRadius: BorderRadius.circular(context.s(9)),
              ),
              child: Icon(
                leadingIcon,
                size: context.s(14),
                color: leadingColor ?? AppColors.brass,
              ),
            ),
            SizedBox(width: context.s(11)),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FigText(
                  label,
                  style: AppText.caption.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                  color: color,
                ),
                if (caption != null) ...[
                  SizedBox(height: context.s(2)),
                  FigText(
                    caption!,
                    style: AppText.caption2.copyWith(fontSize: 10.5),
                    color: AppColors.muted,
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: context.s(12)),
          FigText(
            value,
            style: muted
                ? AppText.caption.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.lineThrough,
                  )
                : emphasis
                ? AppText.label.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  )
                : AppText.caption.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
            color: color,
          ),
        ],
      ),
    );
  }
}
