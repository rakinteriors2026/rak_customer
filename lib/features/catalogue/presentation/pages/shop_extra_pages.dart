import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_layout.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/domain/entities/product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/submit_product_enquiry.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/favourites_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/product_enquiry_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/pages/catalogue_page.dart';
import 'package:rak_customer/features/catalogue/presentation/widgets/product_picker_field.dart';
import 'package:rak_customer/shared/widgets/app_empty_state.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/product_artwork.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class FavouritesPage extends StatelessWidget {
  const FavouritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final favCubit = context.read<FavouritesCubit>()..load();
    return BlocBuilder<ShopBranchCubit, ShopBranch>(
      bloc: sl<ShopBranchCubit>(),
      builder: (context, branch) {
        return BlocBuilder<FavouritesCubit, Set<String>>(
          builder: (context, ids) {
            final loading = favCubit.isLoading && ids.isEmpty;
            final wishlistItems = favCubit.items;
            return RakPage(
              title: 'Your favourites',
              subtitle: ids.isEmpty
                  ? 'Your next favourite is waiting.'
                  : branch.label,
              onBack: () => _leaveShopPage(context),
              child: loading
                  ? const ShimmerListSkeleton(itemCount: 4)
                  : ids.isEmpty
                  ? AppEmptyState(
                      title: 'Nothing saved yet',
                      message:
                          'Browse the collection and keep your favourite pieces here for later.',
                      actionLabel: 'Explore the shop',
                      onAction: () => context.go('/shop'),
                      icon: Icons.favorite_border,
                    )
                  : wishlistItems.isNotEmpty
                  ? _FavouriteGrid(products: wishlistItems)
                  : BlocProvider.value(
                      value: sl<CatalogueCubit>()..load(),
                      child: BlocBuilder<CatalogueCubit, CatalogueState>(
                        buildWhen: (previous, current) =>
                            previous.runtimeType != current.runtimeType,
                        builder: (context, state) {
                          return switch (state) {
                            CatalogueLoading() => const ShimmerListSkeleton(
                              itemCount: 4,
                            ),
                            CatalogueEmpty() => AppEmptyState(
                              title: 'Nothing to show',
                              message:
                                  'Saved pieces are no longer in the catalogue.',
                              actionLabel: 'Explore the shop',
                              onAction: () => context.go('/shop'),
                              icon: Icons.favorite_border,
                            ),
                            CatalogueError(:final message) => AppErrorState(
                              message: message,
                              onRetry: () =>
                                  context.read<CatalogueCubit>().load(),
                            ),
                            CatalogueLoaded(:final allProducts) =>
                              _FavouriteGrid(
                                products: allProducts
                                    .where(
                                      (product) => ids.contains(product.id),
                                    )
                                    .toList(),
                              ),
                          };
                        },
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = ValueNotifier('');

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<CatalogueCubit>()..load(),
      child: BlocBuilder<ShopBranchCubit, ShopBranch>(
        bloc: sl<ShopBranchCubit>(),
        builder: (context, branch) {
          return RakPage(
            title: 'Search',
            subtitle: '${branch.name} · ${branch.area}',
            onBack: () => _leaveShopPage(context),
            child: Padding(
              padding: context.figPagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    autofocus: true,
                    style: AppText.body.fig(context),
                    decoration: InputDecoration(
                      hintText: 'Search furniture',
                      filled: false,
                      fillColor: Colors.transparent,
                      prefixIcon: Icon(
                        CupertinoIcons.search,
                        size: context.s(16),
                        color: AppColors.muted,
                      ),
                      prefixIconConstraints: BoxConstraints(
                        minWidth: context.s(28),
                        minHeight: context.s(28),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        vertical: context.s(10),
                      ),
                      border: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.line),
                      ),
                      enabledBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.line),
                      ),
                      focusedBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.ink),
                      ),
                    ),
                    onChanged: (value) => _query.value = value,
                  ),
                  SizedBox(height: context.s(8)),
                  Expanded(
                    child: BlocBuilder<CatalogueCubit, CatalogueState>(
                      buildWhen: (previous, current) =>
                          previous.runtimeType != current.runtimeType,
                      builder: (context, state) {
                        return switch (state) {
                          CatalogueLoading() => const AppLoading(),
                          CatalogueEmpty() => const AppEmptyState(
                            title: 'No products found',
                            message:
                                'The catalogue is empty right now. Please try again later.',
                            icon: Icons.search_off,
                          ),
                          CatalogueError(:final message) => AppErrorState(
                            message: message,
                            onRetry: () =>
                                context.read<CatalogueCubit>().load(),
                          ),
                          CatalogueLoaded(:final allProducts) =>
                            ValueListenableBuilder<String>(
                              valueListenable: _query,
                              builder: (context, query, _) {
                                final needle = query.trim().toLowerCase();
                                final products = needle.isEmpty
                                    ? allProducts
                                    : allProducts
                                          .where(
                                            (product) => product.name
                                                .toLowerCase()
                                                .contains(needle),
                                          )
                                          .toList();
                                if (products.isEmpty) {
                                  return const FigText(
                                    'No matches yet.',
                                    style: AppText.body,
                                    color: AppColors.muted,
                                  );
                                }
                                return ListView.separated(
                                  itemCount: products.length,
                                  separatorBuilder: (_, _) => const Divider(
                                    height: 1,
                                    color: AppColors.line,
                                  ),
                                  itemBuilder: (context, index) {
                                    return _SearchResult(
                                      product: products[index],
                                    );
                                  },
                                );
                              },
                            ),
                        };
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SearchResult extends StatelessWidget {
  const _SearchResult({required this.product});

  final CatalogueProduct product;

  @override
  Widget build(BuildContext context) {
    final asset = ProductArtwork.assetFor(product.imageHint);
    final thumb = context.s(56);
    return InkWell(
      onTap: () => context.push('/shop/products/${product.id}'),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.s(12)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(context.s(8)),
              child: ColoredBox(
                color: AppColors.sand,
                child: SizedBox(
                  width: thumb,
                  height: thumb,
                  child: Padding(
                    padding: EdgeInsets.all(context.s(6)),
                    child: Image.asset(
                      asset,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: context.s(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText(product.name, style: AppText.label),
                  SizedBox(height: context.s(2)),
                  FigText(
                    product.specs,
                    style: AppText.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

class FiltersPage extends StatefulWidget {
  const FiltersPage({super.key});

  @override
  State<FiltersPage> createState() => _FiltersPageState();
}

class _FiltersPageState extends State<FiltersPage> {
  late CatalogueSort _sort;
  late bool _onlyInStock;
  late SalesMode? _salesMode;

  @override
  void initState() {
    super.initState();
    final state = sl<CatalogueCubit>().state;
    if (state is CatalogueLoaded) {
      _sort = state.sort;
      _onlyInStock = state.onlyInStock;
      _salesMode = state.salesModeFilter;
    } else {
      _sort = CatalogueSort.featured;
      _onlyInStock = false;
      _salesMode = null;
    }
  }

  int _previewCount() {
    final state = sl<CatalogueCubit>().state;
    if (state is! CatalogueLoaded) return 0;
    return state
        .copyWith(
          sort: _sort,
          onlyInStock: _onlyInStock,
          salesModeFilter: _salesMode,
          clearSalesMode: _salesMode == null,
        )
        .products
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final count = _previewCount();
    final hasActive =
        _sort != CatalogueSort.featured || _onlyInStock || _salesMode != null;
    return RakPage(
      title: 'Filter & sort',
      subtitle: 'Refine your product selection.',
      titleStyle: AppText.screenTitle.copyWith(fontSize: 18),
      onBack: () => _leaveShopPage(context),
      bottomBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.s(20),
              context.s(12),
              context.s(20),
              context.s(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: RakButton(
                    label: 'Reset',
                    style: RakButtonStyle.secondary,
                    onPressed: !hasActive
                        ? null
                        : () {
                            sl<CatalogueCubit>().resetFilters();
                            _leaveShopPage(context);
                          },
                  ),
                ),
                SizedBox(width: context.s(12)),
                Expanded(
                  flex: 2,
                  child: RakButton(
                    label: count > 0 ? 'Show $count results' : 'Show results',
                    onPressed: () {
                      sl<CatalogueCubit>().applyFilters(
                        sort: _sort,
                        onlyInStock: _onlyInStock,
                        salesModeFilter: _salesMode,
                        clearSalesMode: _salesMode == null,
                      );
                      _leaveShopPage(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          const FigText('Sort by', style: AppText.label),
          SizedBox(height: context.s(10)),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(context.s(12)),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                _SortOptionRow(
                  label: 'Featured',
                  selected: _sort == CatalogueSort.featured,
                  onTap: () => setState(() => _sort = CatalogueSort.featured),
                ),
                const Divider(height: 1, color: AppColors.line),
                _SortOptionRow(
                  label: 'Price: Low to High',
                  selected: _sort == CatalogueSort.priceLowToHigh,
                  onTap: () =>
                      setState(() => _sort = CatalogueSort.priceLowToHigh),
                ),
                const Divider(height: 1, color: AppColors.line),
                _SortOptionRow(
                  label: 'Price: High to Low',
                  selected: _sort == CatalogueSort.priceHighToLow,
                  onTap: () =>
                      setState(() => _sort = CatalogueSort.priceHighToLow),
                ),
                const Divider(height: 1, color: AppColors.line),
                _SortOptionRow(
                  label: 'Name: A–Z',
                  selected: _sort == CatalogueSort.nameAZ,
                  onTap: () => setState(() => _sort = CatalogueSort.nameAZ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.s(20)),
          const FigText('Availability', style: AppText.label),
          SizedBox(height: context.s(10)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: context.s(14),
              vertical: context.s(10),
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(context.s(12)),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FigText('In stock only', style: AppText.label),
                      SizedBox(height: context.s(2)),
                      const FigText(
                        'Hide pieces currently out of stock',
                        style: AppText.caption,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
                CupertinoSwitch(
                  value: _onlyInStock,
                  activeTrackColor: AppColors.ink,
                  onChanged: (value) => setState(() => _onlyInStock = value),
                ),
              ],
            ),
          ),
          SizedBox(height: context.s(20)),
          const FigText('Purchase type', style: AppText.label),
          SizedBox(height: context.s(10)),
          Wrap(
            spacing: context.s(8),
            runSpacing: context.s(8),
            children: [
              _FilterChip(
                label: 'All',
                selected: _salesMode == null,
                onTap: () => setState(() => _salesMode = null),
              ),
              _FilterChip(
                label: 'Ready to buy',
                selected: _salesMode == SalesMode.fixedPrice,
                onTap: () => setState(() => _salesMode = SalesMode.fixedPrice),
              ),
              _FilterChip(
                label: 'Made to order',
                selected: _salesMode == SalesMode.madeToOrder,
                onTap: () => setState(() => _salesMode = SalesMode.madeToOrder),
              ),
              _FilterChip(
                label: 'Quote only',
                selected: _salesMode == SalesMode.quotationOnly,
                onTap: () =>
                    setState(() => _salesMode = SalesMode.quotationOnly),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SortOptionRow extends StatelessWidget {
  const _SortOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.s(14),
          vertical: context.s(13),
        ),
        child: Row(
          children: [
            Expanded(
              child: FigText(
                label,
                style: AppText.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
                color: AppColors.ink,
              ),
            ),
            Icon(
              selected
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              size: context.s(18),
              color: selected ? AppColors.ink : AppColors.line,
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: context.s(14),
          vertical: context.s(9),
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.surface,
          borderRadius: BorderRadius.circular(context.s(20)),
          border: Border.all(color: selected ? AppColors.ink : AppColors.line),
        ),
        child: FigText(
          label,
          style: AppText.caption.copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
          color: selected ? AppColors.white : AppColors.ink,
        ),
      ),
    );
  }
}

class _FavouriteGrid extends StatelessWidget {
  const _FavouriteGrid({required this.products});

  final List<CatalogueProduct> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return AppEmptyState(
        title: 'Nothing saved is available',
        message:
            'Those pieces are no longer in the catalogue. Browse the shop to find something new.',
        actionLabel: 'Explore the shop',
        onAction: () => context.go('/shop'),
        icon: Icons.favorite_border,
      );
    }
    return GridView.builder(
      padding: context.figPagePadding,
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: context.productCrossAxisCount,
        mainAxisSpacing: context.s(AppLayout.productGap),
        crossAxisSpacing: context.s(AppLayout.productGap),
        mainAxisExtent: context.s(226),
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          key: ValueKey(product.id),
          product: product,
          onTap: () => context.push('/shop/products/${product.id}'),
        );
      },
    );
  }
}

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
          subtitle: 'A consultant will follow up. This is not a checkout.',
          onBack: () => context.pop(),
          child: ListView(
            padding: context.figPagePadding,
            children: [
              ProductPickerField(
                selectedProduct: _selectedProduct,
                initialProductId: widget.initialProductId,
                enabled: !ready.submitting,
                onChanged: (product) =>
                    setState(() => _selectedProduct = product),
              ),
              const SizedBox(height: AppSpacing.sm),
              RakTextField(
                controller: _contact,
                enabled: !ready.submitting,
                label: 'Contact number',
                keyboardType: TextInputType.phone,
                hintText: 'Contact number, if we should call',
              ),
              const SizedBox(height: AppSpacing.sm),
              RakTextField(
                controller: _notes,
                enabled: !ready.submitting,
                label: 'Message *',
                minLines: 4,
                maxLines: 10,
                hintText: 'Tell us about the piece and your space',
              ),
              if (ready.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  ready.errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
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
        );
      },
    );
  }
}

class EnquirySentPage extends StatelessWidget {
  const EnquirySentPage({super.key, this.enquiry});

  final ProductEnquiry? enquiry;

  @override
  Widget build(BuildContext context) {
    final reference = enquiry?.id;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveShopPage(context);
      },
      child: RakPage(
        title: 'Enquiry sent',
        subtitle: reference == null
            ? 'A consultant will be in touch.'
            : 'Reference $reference',
        onBack: () => _leaveShopPage(context),
        child: ListView(
          padding: context.figPagePadding,
          children: [
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: AppColors.white,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              reference == null
                  ? 'This is not an order. We will use the details you shared to prepare a quotation.'
                  : 'Reference $reference is submitted. This is not an order, and nothing was added to your cart.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            if (reference != null) ...[
              RakButton(
                label: 'View enquiry',
                onPressed: () =>
                    context.pushReplacement('/enquiries/$reference'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            RakButton(
              label: 'Back to shop',
              style: reference == null
                  ? RakButtonStyle.primary
                  : RakButtonStyle.secondary,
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

void _leaveShopPage(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/shop');
  }
}
