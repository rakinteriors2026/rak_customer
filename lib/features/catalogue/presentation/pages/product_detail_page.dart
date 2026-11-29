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
          final isSuccess = msg.toLowerCase().contains('added') ||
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
          ProductDetailLoaded(:final product, :final busy, :final cartQuantity) =>
            BlocBuilder<ShopBranchCubit, ShopBranch>(
              bloc: sl<ShopBranchCubit>(),
              builder: (context, branch) {
                return _LoadedDetail(
                  product: product,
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
    required this.busy,
    required this.cartQuantity,
    required this.branch,
    required this.onAddToCart,
    required this.onRequestQuote,
  });

  final CatalogueProduct product;
  final bool busy;
  final int cartQuantity;
  final ShopBranch branch;
  final ProductAction onAddToCart;
  final ProductAction onRequestQuote;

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
            product.availableQuantity != null &&
            product.availableQuantity! < 1;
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
          onBack: () => context.pop(),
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
                    top: context.s(10),
                    right: context.s(10),
                    child: BlocSelector<FavouritesCubit, Set<String>, bool>(
                      selector: (ids) => ids.contains(product.id),
                      builder: (context, saved) {
                        return Material(
                          color: AppColors.surface.withValues(alpha: 0.92),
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
                        );
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.s(20)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: FigText(_priceLabel, style: AppText.heading)),
                  SizedBox(width: context.s(12)),
                  FigText(status, style: AppText.caption),
                ],
              ),
              SizedBox(height: context.s(8)),
              FigText(
                product.description,
                style: AppText.body,
                color: AppColors.muted,
              ),
              SizedBox(height: context.s(20)),
              const Divider(height: 1, color: AppColors.line),
              for (final spec in specs) ...[
                Padding(
                  padding: EdgeInsets.symmetric(vertical: context.s(14)),
                  child: FigText(spec, style: AppText.label),
                ),
                const Divider(height: 1, color: AppColors.line),
              ],
              Padding(
                padding: EdgeInsets.symmetric(vertical: context.s(14)),
                child: FigText(lead, style: AppText.caption),
              ),
              const Divider(height: 1, color: AppColors.line),
              if (product.hasModel) ...[
                _QuietLink(
                  icon: CupertinoIcons.viewfinder,
                  title: 'View in your room',
                  detail: 'Place it, then walk around to see every side',
                  onTap: () => context.push(
                    '/shop/products/${product.id}/ar?hint=${product.imageHint}&specs=${Uri.encodeComponent(product.specs)}',
                    extra: product.name,
                  ),
                ),
                const Divider(height: 1, color: AppColors.line),
              ],
              _QuietLink(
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
              const Divider(height: 1, color: AppColors.line),
              BlocSelector<FavouritesCubit, Set<String>, bool>(
                selector: (ids) => ids.contains(product.id),
                builder: (context, saved) => _QuietLink(
                  icon: saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  title: saved ? 'Saved in wishlist' : 'Saved pieces',
                  detail: saved ? 'View your wishlist' : 'Pieces you kept',
                  onTap: () => context.push('/favourites'),
                ),
              ),
              if (canBuy) ...[
                const Divider(height: 1, color: AppColors.line),
                if (outOfStock)
                  const _QuietLink(
                    icon: CupertinoIcons.cart,
                    title: 'Out of stock',
                    detail: 'Currently unavailable',
                    onTap: null,
                  )
                else if (cartQuantity > 0)
                  _QuietLink(
                    icon: CupertinoIcons.cart_fill,
                    title: 'Added to cart ($cartQuantity)',
                    detail: 'View in your cart',
                    onTap: () => context.push('/cart'),
                  )
                else
                  _QuietLink(
                    icon: CupertinoIcons.cart,
                    title: 'Add to cart',
                    detail: 'Keep this piece in your cart',
                    onTap: busy ? null : () => _handleAddToCart(context),
                  ),
              ],
              SizedBox(height: context.s(20)),
              RakButton(
                label: unavailableHere
                    ? 'Choose another branch'
                    : product.canAddToCart
                    ? (outOfStock
                          ? 'Out of stock'
                          : (cartQuantity > 0 ? 'Go to checkout' : 'Get now'))
                    : 'Request a quote',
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
                          context.push('/enquiry?productId=${product.id}');
                        }
                      },
              ),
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
    final sources = widget.imageUrls.isEmpty ? <String?>[null] : widget.imageUrls;
    final hasMultiple = sources.length > 1;

    return ClipRRect(
      borderRadius: BorderRadius.circular(context.s(12)),
      child: ColoredBox(
        color: AppColors.sand,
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
        padding: EdgeInsets.symmetric(vertical: context.s(16)),
        child: Row(
          children: [
            Icon(
              icon,
              size: context.s(18),
              color: disabled ? AppColors.muted : AppColors.ink,
            ),
            SizedBox(width: context.s(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText(
                    title,
                    style: AppText.label,
                    color: disabled ? AppColors.muted : AppColors.ink,
                  ),
                  SizedBox(height: context.s(2)),
                  FigText(detail, style: AppText.caption),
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
