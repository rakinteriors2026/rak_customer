import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/update_enquiry_status.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/enquiry_detail_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/widgets/enquiry_detail_widgets.dart';
import 'package:rak_customer/features/catalogue/presentation/widgets/enquiry_response_bar.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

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
      )..load(forceRefresh: true),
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
        return RakPage(
          title: enquiry?.productName ?? 'Enquiry',
          subtitle: enquiry == null
              ? 'Quote request'
              : 'Reference ${enquiry.id}',
          titleStyle: AppText.title.copyWith(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
          onBack: () => context.canPop() ? context.pop() : context.go('/shop'),
          bottomBar: state is EnquiryDetailLoaded
              ? EnquiryDetailBottomBar(
                  canRespond: state.enquiry.canRespond,
                  busy: state.busy,
                  onAccept: () => promptEnquiryResponse(context, accept: true),
                  onDecline: () =>
                      promptEnquiryResponse(context, accept: false),
                  onBackToShop: () {
                    if (context.canPop()) context.pop();
                    context.go('/shop');
                  },
                )
              : null,
          child: switch (state) {
            EnquiryDetailLoading() => const ShimmerListSkeleton(itemCount: 3),
            EnquiryDetailError(:final message) => AppErrorState(
              message: message,
              onRetry: () =>
                  context.read<EnquiryDetailCubit>().load(forceRefresh: true),
            ),
            EnquiryDetailLoaded(:final enquiry) => ListView(
              padding: context.figPagePadding,
              children: [
                EnquiryStatusHeader(enquiry: enquiry),
                SizedBox(height: context.s(14)),
                if (enquiry.quotedAmountMinor != null) ...[
                  EnquiryQuoteAmountCard(enquiry: enquiry),
                  SizedBox(height: context.s(14)),
                ] else if (enquiry.quoteNotes != null &&
                    enquiry.quoteNotes!.isNotEmpty) ...[
                  EnquirySectionCard(
                    icon: CupertinoIcons.doc_text,
                    title: 'Quote notes',
                    body: enquiry.quoteNotes!,
                  ),
                  SizedBox(height: context.s(14)),
                ] else if (enquiry.consultantNote != null) ...[
                  EnquirySectionCard(
                    icon: CupertinoIcons.info_circle,
                    title: 'Status update',
                    body: enquiry.consultantNote!,
                  ),
                  SizedBox(height: context.s(14)),
                ],
                EnquirySectionCard(
                  icon: CupertinoIcons.chat_bubble_text,
                  title: 'Submitted details',
                  body: enquiry.message,
                ),
                if (enquiry.customerNotes != null &&
                    enquiry.customerNotes!.isNotEmpty) ...[
                  SizedBox(height: context.s(14)),
                  EnquirySectionCard(
                    icon: CupertinoIcons.reply,
                    title: 'Your response',
                    body: enquiry.customerNotes!,
                  ),
                ],
                SizedBox(height: context.s(14)),
                EnquiryDatesCard(enquiry: enquiry),
                SizedBox(height: context.s(16)),
              ],
            ),
          },
        );
      },
    );
  }
}
