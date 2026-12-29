import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/domain/entities/product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/submit_product_enquiry.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/product_enquiry_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/widgets/product_picker_field.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class ProductEnquiryPage extends StatelessWidget {
  const ProductEnquiryPage({super.key, this.productId, this.accountId});

  final String? productId;
  final String? accountId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProductEnquiryCubit(
        submitProductEnquiry: sl<SubmitProductEnquiry>(),
        productId: productId,
        accountId: accountId,
      ),
      child: _ProductEnquiryView(initialProductId: productId),
    );
  }
}

class _ProductEnquiryView extends StatefulWidget {
  const _ProductEnquiryView({this.initialProductId});
  final String? initialProductId;

  @override
  State<_ProductEnquiryView> createState() => _ProductEnquiryViewState();
}

class _ProductEnquiryViewState extends State<_ProductEnquiryView> {
  CatalogueProduct? _selectedProduct;
  final _contact = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    final session = context.read<SessionCubit>().state;
    if (session is SessionAuthenticated && session.account.phone.isNotEmpty) {
      _contact.text = session.account.phone;
    }
  }

  @override
  void dispose() {
    _contact.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductEnquiryCubit, ProductEnquiryState>(
      listener: (context, state) {
        if (state is ProductEnquirySuccess) {
          RakToast.success(context, 'Enquiry sent successfully.');
          context.pushReplacement('/enquiry/sent', extra: state.enquiry);
        } else if (state is ProductEnquiryReady && state.errorMessage != null) {
          RakToast.error(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        final ready = state is ProductEnquiryReady
            ? state
            : const ProductEnquiryReady();
        return RakPage(
          title: 'Request a quote',
          subtitle: 'A consultant will follow up within 24 hrs.',
          titleStyle: AppText.title.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
          onBack: () => context.pop(),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              Container(
                padding: EdgeInsets.all(context.s(16)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(context.s(16)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProductPickerField(
                      selectedProduct: _selectedProduct,
                      initialProductId: widget.initialProductId,
                      enabled: !ready.submitting,
                      onChanged: (p) => setState(() => _selectedProduct = p),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    RakTextField(
                      controller: _contact,
                      enabled: !ready.submitting,
                      label: 'Contact number',
                      keyboardType: TextInputType.phone,
                      hintText: '98765 43210',
                      style: AppText.body.copyWith(fontWeight: FontWeight.w500),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 16, right: 10),
                        child: Text('+91', style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink)),
                      ),
                      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    RakTextField(
                      controller: _notes,
                      enabled: !ready.submitting,
                      label: 'Message *',
                      minLines: 4,
                      maxLines: 8,
                      hintText: 'Tell us about the piece and your space',
                    ),
                    if (ready.errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      FigText(ready.errorMessage!, style: AppText.caption2.copyWith(color: AppColors.error), color: AppColors.error),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    RakButton(
                      label: ready.submitting ? 'Sending…' : 'Send enquiry',
                      loading: ready.submitting,
                      onPressed: ready.submitting
                          ? null
                          : () => context.read<ProductEnquiryCubit>().submit(
                              EnquiryDraft(
                                furnitureType: _selectedProduct?.name ?? '',
                                dimensions: '',
                                room: '',
                                contact: _contact.text,
                                notes: _notes.text,
                              ),
                              selectedProductId: _selectedProduct?.id,
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: EdgeInsets.all(context.s(13)),
                decoration: BoxDecoration(
                  color: AppColors.soft.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(context.s(12)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(CupertinoIcons.shield, size: context.s(15), color: AppColors.brass),
                    SizedBox(width: context.s(10)),
                    Expanded(
                      child: FigText(
                        'Your details stay private and are only shared with your assigned RAK Interiors consultant. Typical response time is within 24 hours.',
                        style: AppText.caption2.copyWith(fontSize: 10.5, color: AppColors.muted, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class EnquirySentPage extends StatelessWidget {
  const EnquirySentPage({super.key, this.enquiry});
  final ProductEnquiry? enquiry;

  void _leave(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/shop');

  @override
  Widget build(BuildContext context) {
    final reference = enquiry?.id;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: RakPage(
        title: 'Enquiry sent',
        subtitle: reference == null ? 'A consultant will be in touch.' : 'Reference $reference',
        onBack: () => _leave(context),
        child: ListView(
          padding: context.figPagePadding,
          children: [
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                child: const Icon(Icons.check, color: AppColors.white, size: 48),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              reference == null
                  ? 'This is not an order. We will use the details you shared to prepare a quotation.'
                  : 'Reference $reference is submitted. This is not an order, and nothing was added to your cart.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            if (reference != null) ...[
              RakButton(label: 'View enquiry', onPressed: () => context.pushReplacement('/enquiries/$reference')),
              const SizedBox(height: AppSpacing.sm),
            ],
            RakButton(
              label: 'Back to shop',
              style: reference == null ? RakButtonStyle.primary : RakButtonStyle.secondary,
              onPressed: () {
                if (context.canPop()) context.pop();
                context.go('/shop');
              },
            ),
          ],
        ),
      ),
    );
  }
}
