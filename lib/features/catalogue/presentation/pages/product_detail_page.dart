import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/money.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/cart/domain/usecases/get_cart.dart';
import 'package:rak_customer/features/cart/domain/usecases/update_cart_line_quantity.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/favourites_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/product_detail_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/is_product_available_at_branch.dart';
import 'package:rak_customer/shared/formatters/money_formatter.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/product_artwork.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

typedef ProductAction = Future<String> Function(CatalogueProduct product);

class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage({
    super.key,
    required this.productId,
    required this.onAddToCart,
    required this.onRequestQuote,
    this.accountId,
  });

  final String productId;
  final ProductAction onAddToCart;
  final ProductAction onRequestQuote;
  final String? accountId;

  @override
  Widget build(BuildContext context) {
    sl<FavouritesCubit>().load();
    return BlocProvider(
      create: (_) =>
          sl<ProductDetailCubit>()..load(productId, accountId: accountId),
      child: _ProductDetailView(
        productId: productId,
        accountId: accountId,
        onAddToCart: onAddToCart,
        onRequestQuote: onRequestQuote,
      ),
    );
  }
}

class _ProductDetailView extends StatelessWidget {
  const _ProductDetailView({
    required this.productId,
    this.accountId,
    required this.onAddToCart,
    required this.onRequestQuote,
  });

  final String productId;
  final String? accountId;
  final ProductAction onAddToCart;
  final ProductAction onRequestQuote;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductDetailCubit, ProductDetailState>(
      listenWhen: (previous, current) {
        if (current is! ProductDetailLoaded || current.notice == null) {
          return false;
        }
        return previous is! ProductDetailLoaded ||
            previous.notice != current.notice;
      },
      listener: (context, state) {
        if (state is ProductDetailLoaded && state.notice != null) {
          final msg = state.notice!;
          final isSuccess =
              msg.toLowerCase().contains('added') ||
              msg.toLowerCase().contains('sent') ||
              msg.toLowerCase().contains('follow up');
          if (isSuccess) {
            RakToast.success(context, msg);
          } else {
            RakToast.error(context, msg);
          }
        }
      },
      buildWhen: (previous, current) {
        if (previous is ProductDetailLoaded && current is ProductDetailLoaded) {
          return previous.product != current.product ||
              previous.busy != current.busy ||
              previous.cartQuantity != current.cartQuantity;
        }
        return previous.runtimeType != current.runtimeType;
      },
      builder: (context, state) {
        return switch (state) {
          ProductDetailLoading() => const RakPage(
            title: 'Product',
            subtitle: 'Loading details',
            child: AppLoading(),
          ),
          ProductDetailError(:final message) => RakPage(
            title: 'Product',
            subtitle: 'Something went wrong',
            onBack: () => context.pop(),
            child: AppErrorState(
              message: message,
              onRetry: () => context.read<ProductDetailCubit>().load(
                productId,
                accountId: accountId,
                forceRefresh: true,
              ),
            ),
          ),
          ProductDetailLoaded(
            :final product,
            :final busy,
            :final cartQuantity,
          ) =>
            BlocBuilder<ShopBranchCubit, ShopBranch>(
              bloc: sl<ShopBranchCubit>(),
              builder: (context, branch) {
                return _LoadedDetail(
                  product: product,
                  accountId: accountId,
                  busy: busy,
                  cartQuantity: cartQuantity,
                  branch: branch,
                  onAddToCart: onAddToCart,
                  onRequestQuote: onRequestQuote,
                );
              },
            ),
        };
      },
    );
  }
}

class _LoadedDetail extends StatelessWidget {
  const _LoadedDetail({
    required this.product,
    this.accountId,
    required this.busy,
    required this.cartQuantity,
    required this.branch,
    required this.onAddToCart,
    required this.onRequestQuote,
  });

  final CatalogueProduct product;
  final String? accountId;
  final bool busy;
  final int cartQuantity;
  final ShopBranch branch;
  final ProductAction onAddToCart;
  final ProductAction onRequestQuote;

  Future<void> _decrementCart(BuildContext context) async {
    if (cartQuantity <= 0) return;
    final cartResult = await sl<GetCart>()(accountId: accountId);
    if (!context.mounted) return;
    final cart = cartResult.valueOrNull;
    if (cart == null) return;
    final line = cart.lines.where((l) => l.productId == product.id).firstOrNull;
    if (line == null) return;
    final result = await sl<UpdateCartLineQuantity>()(
      lineId: line.id,
      quantity: line.quantity - 1,
      accountId: accountId,
    );
    if (!context.mounted) return;
    result.fold(
      onSuccess: (_) {},
      onFailure: (failure) =>
          context.read<ProductDetailCubit>().showNotice(failure.message),
    );
  }

  Future<bool> _handleAddToCart(BuildContext context) async {
    final stock = product.availableQuantity;
    if (stock != null && stock <= 0) {
      context.read<ProductDetailCubit>().showNotice('Out of stock.');
      return false;
    }
    if (stock != null && cartQuantity >= stock) {
      context.read<ProductDetailCubit>().showNotice(
        'Only $stock available in stock.',
      );
      return false;
    }
    final notice = await onAddToCart(product);
    if (!context.mounted) return false;
    if (notice == 'Added to cart') {
      context.read<ProductDetailCubit>().markAddedToCart(notice: notice);
      return true;
    }
    context.read<ProductDetailCubit>().showNotice(notice);
    return false;
  }

  String get _priceLabel {
    if (product.priceMinor == null) return 'Price on request';
    return MoneyFormatter.format(
      Money(minorUnits: product.priceMinor!, currency: product.currency),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      key: ValueKey(branch.id),
      future: sl<IsProductAvailableAtBranch>()(productId: product.id),
      builder: (context, snapshot) {
        final available = snapshot.data?.valueOrNull ?? true;
        final canBuy = product.canAddToCart && available;
        final unavailableHere = product.canAddToCart && !available;
        final outOfStock =
            product.availableQuantity != null && product.availableQuantity! < 1;
        final lead = switch (product.salesMode) {
          SalesMode.madeToOrder =>
            'About 6–8 weeks. Delivery charge confirmed at checkout.',
          SalesMode.quotationOnly =>
            'Quoted separately. This piece is not added to the cart.',
          SalesMode.fixedPrice =>
            'About 5–7 working days. Delivery charge confirmed at checkout.',
        };
        final status = unavailableHere
            ? 'Unavailable here'
            : outOfStock
            ? 'Out of stock'
            : switch (product.salesMode) {
                SalesMode.madeToOrder => 'Made to order',
                SalesMode.quotationOnly => 'Quote only',
                SalesMode.fixedPrice => 'In stock',
              };
        final specs = product.specs
            .split('·')
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .map((part) => part[0].toUpperCase() + part.substring(1))
            .toList();
        return RakPage(
          title: product.name,
          subtitle: '${branch.name} · ${branch.area}',
          titleStyle: AppText.title.copyWith(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
          onBack: () => context.pop(),
          bottomBar: DecoratedBox(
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
                  context.s(10),
                ),
                child: Row(
                  children: [
                    if (canBuy && !outOfStock) ...[
                      Expanded(
                        child: RakButton(
                          label: cartQuantity > 0
                              ? 'In bag ($cartQuantity)'
                              : 'Add to Bag',
                          style: RakButtonStyle.secondary,
                          onPressed: busy
                              ? null
                              : () {
                                  if (cartQuantity > 0) {
                                    context.push('/cart');
                                  } else {
                                    _handleAddToCart(context);
                                  }
                                },
                        ),
                      ),
                      SizedBox(width: context.s(12)),
                    ],
                    Expanded(
                      child: RakButton(
                        label: unavailableHere
                            ? 'Choose another branch'
                            : product.canAddToCart
                            ? (outOfStock
                                  ? 'Out of stock'
                                  : (cartQuantity > 0
                                        ? 'Go to checkout'
                                        : 'Get now'))
                            : 'Request Quote',
                        loading: busy,
                        onPressed: (busy || (canBuy && outOfStock))
                            ? null
                            : () async {
                                if (unavailableHere) {
                                  context.push('/shop/unavailable');
                                  return;
                                }
                                if (canBuy) {
                                  if (cartQuantity > 0) {
                                    context.push('/checkout');
                                    return;
                                  }
                                  final added = await _handleAddToCart(context);
                                  if (added && context.mounted) {
                                    context.push('/checkout');
                                  }
                                } else {
                                  context.push(
                                    '/enquiry?productId=${product.id}',
                                  );
                                }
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
              Stack(
                children: [
                  _ProductGallery(
                    imageHint: product.imageHint,
                    imageUrls: product.imageUrls,
                  ),
                  Positioned(
                    top: context.s(12),
                    left: context.s(12),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.s(10),
                        vertical: context.s(4),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        switch (product.salesMode) {
                          SalesMode.madeToOrder => 'MADE TO ORDER',
                          SalesMode.quotationOnly => 'BESPOKE',
                          SalesMode.fixedPrice => 'READY STOCK',
                        },
                        style: AppText.caption2.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: product.canAddToCart
                              ? AppColors.ink
                              : AppColors.brass,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: context.s(10),
                    right: context.s(10),
                    child: BlocSelector<FavouritesCubit, Set<String>, bool>(
                      selector: (ids) => ids.contains(product.id),
                      builder: (context, saved) {
                        return DecoratedBox(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x181C1917),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Material(
                            color: AppColors.surface.withValues(alpha: 0.95),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () async {
                                final err = await context
                                    .read<FavouritesCubit>()
                                    .toggle(product.id);
                                if (err != null && context.mounted) {
                                  RakToast.error(context, err);
                                }
                              },
                              child: SizedBox(
                                width: context.s(36),
                                height: context.s(36),
                                child: Icon(
                                  saved
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: saved
                                      ? AppColors.logoRed
                                      : AppColors.muted,
                                  size: context.s(18),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.s(16)),
              Container(
                padding: EdgeInsets.all(context.s(16)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(context.s(16)),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: FigText(
                            _priceLabel,
                            style: AppText.title.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                            color: AppColors.success,
                          ),
                        ),
                        SizedBox(width: context.s(10)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.s(11),
                            vertical: context.s(4.5),
                          ),
                          decoration: BoxDecoration(
                            color: (unavailableHere || outOfStock)
                                ? AppColors.soft
                                : AppColors.successBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: (unavailableHere || outOfStock)
                                  ? AppColors.line
                                  : AppColors.successBorder,
                            ),
                          ),
                          child: FigText(
                            status,
                            style: AppText.caption2.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: (unavailableHere || outOfStock)
                                  ? AppColors.muted
                                  : AppColors.success,
                            ),
                            color: (unavailableHere || outOfStock)
                                ? AppColors.muted
                                : AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.s(8)),
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.clock,
                          size: context.s(12),
                          color: AppColors.brass,
                        ),
                        SizedBox(width: context.s(6)),
                        Expanded(
                          child: FigText(
                            lead,
                            style: AppText.caption2.copyWith(fontSize: 11),
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    if (product.description.trim().isNotEmpty) ...[
                      const Divider(height: 22, color: AppColors.line),
                      FigText(
                        product.description,
                        style: AppText.caption.copyWith(
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                        color: AppColors.buttonPrimary,
                      ),
                    ],
                  ],
                ),
              ),
              if (canBuy && !outOfStock) ...[
                SizedBox(height: context.s(14)),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(16),
                    vertical: context.s(12),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(context.s(16)),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FigText(
                            'Quantity',
                            style: AppText.caption.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                            color: AppColors.ink,
                          ),
                          if (product.availableQuantity != null)
                            FigText(
                              '${product.availableQuantity} available',
                              style: AppText.caption2.copyWith(fontSize: 10.5),
                              color: AppColors.muted,
                            ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: EdgeInsets.all(context.s(3)),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(context.s(12)),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _QtyButton(
                              icon: CupertinoIcons.minus,
                              onTap: (busy || cartQuantity <= 0)
                                  ? null
                                  : () => _decrementCart(context),
                            ),
                            SizedBox(
                              width: context.s(32),
                              child: FigText(
                                '$cartQuantity',
                                textAlign: TextAlign.center,
                                style: AppText.caption.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                                color: AppColors.ink,
                              ),
                            ),
                            _QtyButton(
                              icon: CupertinoIcons.plus,
                              onTap: busy
                                  ? null
                                  : () => _handleAddToCart(context),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (specs.isNotEmpty) ...[
                SizedBox(height: context.s(14)),
                _SpecsAccordion(specs: specs),
              ],
              SizedBox(height: context.s(14)),
              Row(
                children: [
                  const Expanded(
                    child: _MiniTrustPill(
                      icon: CupertinoIcons.shield_fill,
                      label: '10-Yr Warranty',
                    ),
                  ),
                  SizedBox(width: context.s(8)),
                  const Expanded(
                    child: _MiniTrustPill(
                      icon: CupertinoIcons.hammer_fill,
                      label: 'Direct Factory',
                    ),
                  ),
                  SizedBox(width: context.s(8)),
                  const Expanded(
                    child: _MiniTrustPill(
                      icon: CupertinoIcons.checkmark_seal_fill,
                      label: 'Quality Check',
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.s(18)),
              Padding(
                padding: EdgeInsets.only(
                  left: context.s(2),
                  bottom: context.s(8),
                ),
                child: FigText(
                  'More options',
                  style: AppText.caption2.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  color: AppColors.muted,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(context.s(16)),
                  border: Border.all(color: AppColors.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    if (product.hasModel) ...[
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.s(16),
                        ),
                        child: _QuietLink(
                          icon: CupertinoIcons.viewfinder,
                          title: 'View in your room',
                          detail:
                              'Place it, then walk around to see every side',
                          onTap: () => context.push(
                            '/shop/products/${product.id}/ar?hint=${product.imageHint}&specs=${Uri.encodeComponent(product.specs)}',
                            extra: product.name,
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.line),
                    ],
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: context.s(16)),
                      child: _QuietLink(
                        icon: CupertinoIcons.cube,
                        title: 'Visualise',
                        detail: _visualiseDetail(product),
                        onTap: () => context.push(
                          '/shop/products/${product.id}/visualise'
                          '?hint=${product.imageHint}'
                          '&specs=${Uri.encodeComponent(product.specs)}'
                          '&img=${Uri.encodeComponent(product.primaryImageUrl ?? '')}'
                          '&model=${product.hasModel}'
                          '&spin=${product.hasSpin}',
                          extra: product.name,
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: context.s(16)),
                      child: _QuietLink(
                        icon: CupertinoIcons.doc_text,
                        title: 'Request a quote',
                        detail: 'Custom dimensions or bulk pricing',
                        onTap: () =>
                            context.push('/enquiry?productId=${product.id}'),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: context.s(16)),
                      child: BlocSelector<FavouritesCubit, Set<String>, bool>(
                        selector: (ids) => ids.contains(product.id),
                        builder: (context, saved) => _QuietLink(
                          icon: saved
                              ? CupertinoIcons.heart_fill
                              : CupertinoIcons.heart,
                          title: saved ? 'Saved in wishlist' : 'Saved pieces',
                          detail: saved
                              ? 'View your wishlist'
                              : 'Pieces you kept',
                          onTap: () => context.push('/favourites'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: context.s(16)),
            ],
          ),
        );
      },
    );
  }
}

String _visualiseDetail(CatalogueProduct product) {
  if (product.hasSpin && product.hasModel) return '360°, AI room and AR';
  if (product.hasModel) return 'AI room and AR';
  if (product.hasSpin) return '360° and AI room';
  return 'AI room concept';
}

class _ProductGallery extends StatefulWidget {
  const _ProductGallery({required this.imageHint, required this.imageUrls});

  final String imageHint;
  final List<String> imageUrls;

  @override
  State<_ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<_ProductGallery> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Fall back to the legacy hint when no real media is available so
    // quote-only / unmediaed products still render a single image.
    final sources = widget.imageUrls.isEmpty
        ? <String?>[null]
        : widget.imageUrls;
    final hasMultiple = sources.length > 1;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(context.s(18)),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D1C1917),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: context.s(280),
        width: double.infinity,
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: sources.length,
              onPageChanged: (value) => setState(() => _index = value),
              itemBuilder: (context, i) => ProductArtwork(
                imageHint: widget.imageHint,
                imageUrl: sources[i],
                fit: BoxFit.cover,
              ),
            ),
            if (hasMultiple)
              Positioned(
                left: 0,
                right: 0,
                bottom: context.s(10),
                child: _GalleryDots(count: sources.length, index: _index),
              ),
          ],
        ),
      ),
    );
  }
}

class _GalleryDots extends StatelessWidget {
  const _GalleryDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: EdgeInsets.symmetric(horizontal: context.s(3)),
          width: context.s(active ? 18 : 6),
          height: context.s(6),
          decoration: BoxDecoration(
            color: active
                ? AppColors.brass
                : AppColors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(context.s(3)),
          ),
        );
      }),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Material(
      color: disabled ? AppColors.canvas : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.s(9)),
        side: BorderSide(color: disabled ? Colors.transparent : AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(context.s(9)),
        child: SizedBox(
          width: context.s(30),
          height: context.s(30),
          child: Icon(
            icon,
            size: context.s(14),
            color: disabled ? AppColors.subtle : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _MiniTrustPill extends StatelessWidget {
  const _MiniTrustPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.s(6),
        vertical: context.s(8),
      ),
      decoration: BoxDecoration(
        color: AppColors.soft.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(context.s(10)),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: context.s(11), color: AppColors.brass),
          SizedBox(width: context.s(4)),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption2.copyWith(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecsAccordion extends StatefulWidget {
  const _SpecsAccordion({required this.specs});

  final List<String> specs;

  @override
  State<_SpecsAccordion> createState() => _SpecsAccordionState();
}

class _SpecsAccordionState extends State<_SpecsAccordion> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(context.s(16)),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.s(14),
                vertical: context.s(13),
              ),
              child: Row(
                children: [
                  Container(
                    width: context.s(28),
                    height: context.s(28),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(context.s(8)),
                    ),
                    child: Icon(
                      CupertinoIcons.list_bullet,
                      size: context.s(14),
                      color: AppColors.brass,
                    ),
                  ),
                  SizedBox(width: context.s(10)),
                  Expanded(
                    child: FigText(
                      'Specifications',
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                      color: AppColors.ink,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      CupertinoIcons.chevron_down,
                      size: context.s(15),
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1, color: AppColors.line),
            for (var i = 0; i < widget.specs.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.line),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(14),
                  vertical: context.s(11),
                ),
                child: Row(
                  children: [
                    Container(
                      width: context.s(6),
                      height: context.s(6),
                      decoration: const BoxDecoration(
                        color: AppColors.brass,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: context.s(10)),
                    Expanded(
                      child: FigText(
                        RegExp(r'^\d+$').hasMatch(widget.specs[i].trim())
                            ? 'Qty: ${widget.specs[i].trim()}'
                            : widget.specs[i],
                        style: AppText.caption2.copyWith(
                          fontSize: 11.5,
                          color: AppColors.ink,
                        ),
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _QuietLink extends StatelessWidget {
  const _QuietLink({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.s(13)),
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
                icon,
                size: context.s(16),
                color: disabled ? AppColors.subtle : AppColors.brass,
              ),
            ),
            SizedBox(width: context.s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText(
                    title,
                    style: AppText.caption.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: disabled ? AppColors.muted : AppColors.ink,
                    ),
                    color: disabled ? AppColors.muted : AppColors.ink,
                  ),
                  SizedBox(height: context.s(1.5)),
                  FigText(
                    detail,
                    style: AppText.caption2.copyWith(fontSize: 10.5),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            if (!disabled)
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
