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
import 'package:rak_customer/features/catalogue/domain/usecases/get_product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/list_product_enquiries.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/update_enquiry_status.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/enquiry_detail_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/enquiry_list_cubit.dart';
import 'package:rak_customer/shared/formatters/date_formatter.dart';
import 'package:rak_customer/shared/formatters/money_formatter.dart';
import 'package:rak_customer/shared/widgets/app_empty_state.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_info_card.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_status_banner.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class EnquiryListPage extends StatelessWidget {
  const EnquiryListPage({super.key, this.accountId});

  final String? accountId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EnquiryListCubit(
        listProductEnquiries: sl<ListProductEnquiries>(),
        accountId: accountId,
      )..load(),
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
          titleStyle: AppText.screenTitle.copyWith(fontSize: 17),
          onBack: () => _leaveEnquiryPage(context),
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
            EnquiryListLoaded(:final enquiries) => ListView(
              padding: context.figPagePadding,
              children: [
                for (final enquiry in enquiries) ...[
                  RakInfoCard(
                    title:
                        '${enquiry.productName ?? 'Quote enquiry'} · ${enquiry.statusLabel}',
                    detail: _listDetail(enquiry),
                    titleStyle: AppText.label.fig(context).copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    detailStyle: AppText.caption.fig(context).copyWith(
                      fontSize: 11.5,
                      color: AppColors.muted,
                    ),
                    onTap: () => context.push('/enquiries/${enquiry.id}'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          },
        );
      },
    );
  }

  String _listDetail(ProductEnquiry enquiry) {
    final parts = <String>[
      if (enquiry.quotedAmountMinor != null)
        'Quoted: ${MoneyFormatter.format(Money(minorUnits: enquiry.quotedAmountMinor!, currency: enquiry.currency))}',
      enquiry.summary,
    ];
    return parts.join('\n');
  }
}

class EnquiryDetailPage extends StatelessWidget {
  const EnquiryDetailPage({super.key, required this.enquiryId});

  final String enquiryId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EnquiryDetailCubit(
        getProductEnquiry: sl<GetProductEnquiry>(),
        updateEnquiryStatus: sl<UpdateEnquiryStatus>(),
        enquiryId: enquiryId,
      )..load(),
      child: const _EnquiryDetailView(),
    );
  }
}

class _EnquiryDetailView extends StatelessWidget {
  const _EnquiryDetailView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EnquiryDetailCubit, EnquiryDetailState>(
      listenWhen: (previous, current) =>
          current is EnquiryDetailLoaded && current.notice != null,
      listener: (context, state) {
        if (state is EnquiryDetailLoaded && state.notice != null) {
          if (state.isErrorNotice) {
            RakToast.error(context, state.notice!);
          } else {
            RakToast.success(context, state.notice!);
          }
        }
      },
      builder: (context, state) {
        final enquiry = state is EnquiryDetailLoaded ? state.enquiry : null;
        final cardTitleStyle = AppText.label.fig(context).copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        );
        final cardDetailStyle = AppText.caption.fig(context).copyWith(
          fontSize: 12,
          color: AppColors.muted,
        );
        return RakPage(
          title: enquiry?.productName ?? 'Enquiry',
          subtitle: enquiry == null
              ? 'Quote request'
              : 'Reference ${enquiry.id}',
          titleStyle: AppText.screenTitle.copyWith(fontSize: 17),
          onBack: () => _leaveEnquiryPage(context),
          child: switch (state) {
            EnquiryDetailLoading() => const ShimmerListSkeleton(itemCount: 3),
            EnquiryDetailError(:final message) => AppErrorState(
              message: message,
              onRetry: () =>
                  context.read<EnquiryDetailCubit>().load(forceRefresh: true),
            ),
            EnquiryDetailLoaded(:final enquiry, :final busy) => ListView(
              padding: context.figPagePadding,
              children: [
                RakStatusBanner(text: 'Status · ${enquiry.statusLabel}'),
                const SizedBox(height: AppSpacing.md),
                if (enquiry.quotedAmountMinor != null) ...[
                  RakInfoCard(
                    title:
                        'Quoted amount · ${MoneyFormatter.format(Money(minorUnits: enquiry.quotedAmountMinor!, currency: enquiry.currency))}',
                    detail:
                        enquiry.quoteNotes ??
                        'Review the quoted amount and respond below.',
                    titleStyle: cardTitleStyle,
                    detailStyle: cardDetailStyle,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                RakInfoCard(
                  title: 'Submitted details',
                  detail: enquiry.message,
                  titleStyle: cardTitleStyle,
                  detailStyle: cardDetailStyle,
                ),
                if (enquiry.customerNotes != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  RakInfoCard(
                    title: 'Your response',
                    detail: enquiry.customerNotes!,
                    titleStyle: cardTitleStyle,
                    detailStyle: cardDetailStyle,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Sent ${DateFormatter.displayDate(enquiry.createdAt)}',
                  style: AppText.caption.fig(context).copyWith(fontSize: 11.5),
                ),
                const SizedBox(height: AppSpacing.md),
                if (enquiry.canRespond) ...[
                  RakButton(
                    label: busy ? 'Submitting…' : 'Accept quote',
                    loading: busy,
                    onPressed: busy
                        ? null
                        : () => _promptResponse(context, accept: true),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  RakButton(
                    label: 'Decline quote',
                    style: RakButtonStyle.secondary,
                    onPressed: busy
                        ? null
                        : () => _promptResponse(context, accept: false),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                RakButton(
                  label: 'Back to shop',
                  style: RakButtonStyle.secondary,
                  onPressed: () {
                    if (context.canPop()) context.pop();
                    context.go('/shop');
                  },
                ),
              ],
            ),
          },
        );
      },
    );
  }

  Future<void> _promptResponse(
    BuildContext context, {
    required bool accept,
  }) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(accept ? 'Accept quote' : 'Decline quote'),
        content: RakTextField(
          controller: controller,
          maxLines: 3,
          hintText: accept
              ? 'Optional note (e.g. Approved, please proceed.)'
              : 'Optional reason (e.g. Exceeds budget)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(accept ? 'Accept' : 'Decline'),
          ),
        ],
      ),
    );
    final note = controller.text.trim();
    controller.dispose();
    if (confirmed != true || !context.mounted) return;
    final cubit = context.read<EnquiryDetailCubit>();
    if (accept) {
      await cubit.accept(notes: note.isEmpty ? null : note);
    } else {
      await cubit.decline(reason: note.isEmpty ? null : note);
    }
  }
}

void _leaveEnquiryPage(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/shop');
  }
}
