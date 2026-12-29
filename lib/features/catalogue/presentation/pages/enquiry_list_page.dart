import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/money.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/entities/product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/list_product_enquiries.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/enquiry_list_cubit.dart';
import 'package:rak_customer/shared/formatters/money_formatter.dart';
import 'package:rak_customer/shared/widgets/app_empty_state.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

class EnquiryListPage extends StatelessWidget {
  const EnquiryListPage({super.key, this.accountId});

  final String? accountId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EnquiryListCubit(
        listProductEnquiries: sl<ListProductEnquiries>(),
        accountId: accountId,
      )..load(forceRefresh: true),
      child: const _EnquiryListView(),
    );
  }
}

class _EnquiryListView extends StatelessWidget {
  const _EnquiryListView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EnquiryListCubit, EnquiryListState>(
      builder: (context, state) {
        return RakPage(
          title: 'Quote enquiries',
          subtitle: 'Separate from your cart and orders.',
          titleStyle: AppText.title.copyWith(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
          onBack: () => context.canPop() ? context.pop() : context.go('/shop'),
          child: switch (state) {
            EnquiryListLoading() => const ShimmerListSkeleton(itemCount: 4),
            EnquiryListEmpty() => AppEmptyState(
              title: 'No enquiries yet',
              message:
                  'Quote-only and custom furniture requests appear here after you send them.',
              actionLabel: 'Request a quote',
              onAction: () => context.push('/enquiry'),
              icon: Icons.forum_outlined,
            ),
            EnquiryListError(:final message) => AppErrorState(
              message: message,
              onRetry: () =>
                  context.read<EnquiryListCubit>().load(forceRefresh: true),
            ),
            EnquiryListLoaded(:final enquiries) => RefreshIndicator(
              color: AppColors.brass,
              onRefresh: () => context.read<EnquiryListCubit>().load(
                forceRefresh: true,
                silent: true,
              ),
              child: ListView.separated(
                padding: context.figPagePadding,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: enquiries.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) => _EnquiryCard(
                  enquiry: enquiries[index],
                  onTap: () async {
                    await context.push('/enquiries/${enquiries[index].id}');
                    if (context.mounted) {
                      context.read<EnquiryListCubit>().load(
                        forceRefresh: true,
                        silent: true,
                      );
                    }
                  },
                ),
              ),
            ),
          },
        );
      },
    );
  }
}

class _EnquiryCard extends StatelessWidget {
  const _EnquiryCard({required this.enquiry, required this.onTap});

  final ProductEnquiry enquiry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isAccepted = enquiry.status.toLowerCase() == 'accepted';
    final detail = [
      if (enquiry.quotedAmountMinor != null)
        'Quoted: ${MoneyFormatter.format(Money(minorUnits: enquiry.quotedAmountMinor!, currency: enquiry.currency))}',
      enquiry.summary,
    ].join('\n');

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
          padding: EdgeInsets.all(context.s(15)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      enquiry.productName ?? 'Quote enquiry',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  SizedBox(width: context.s(8)),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.s(8),
                      vertical: context.s(3),
                    ),
                    decoration: BoxDecoration(
                      color: isAccepted ? AppColors.successBg : AppColors.soft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      enquiry.statusLabel,
                      style: AppText.caption2.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isAccepted ? AppColors.success : AppColors.brass,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.s(6)),
              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption2.copyWith(
                  fontSize: 11.5,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
