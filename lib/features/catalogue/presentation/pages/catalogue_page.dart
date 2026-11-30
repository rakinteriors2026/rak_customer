import 'dart:async';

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
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/favourites_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/shared/formatters/money_formatter.dart';
import 'package:rak_customer/shared/widgets/app_empty_state.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/product_artwork.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';
import 'package:rak_customer/shared/widgets/rak_toast.dart';

class CataloguePage extends StatefulWidget {
  const CataloguePage({super.key, required this.watchCartCount});

  final Stream<int> Function() watchCartCount;

  @override
  State<CataloguePage> createState() => _CataloguePageState();
}

class _CataloguePageState extends State<CataloguePage> {
  late final CatalogueCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<CatalogueCubit>()..load();
    sl<FavouritesCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: _CatalogueView(watchCartCount: widget.watchCartCount),
    );
  }
}

class _CatalogueView extends StatelessWidget {
  const _CatalogueView({required this.watchCartCount});

  final Stream<int> Function() watchCartCount;

  @override
  Widget build(BuildContext context) {
    return RakPage(
      header: _ShopHeader(watchCartCount: watchCartCount),
      contentGap: 8,
      child: BlocBuilder<CatalogueCubit, CatalogueState>(
        buildWhen: (previous, current) {
          if (previous is CatalogueLoaded && current is CatalogueLoaded) {
            return false;
          }
          return previous.runtimeType != current.runtimeType;
        },
        builder: (context, state) {
          return switch (state) {
            CatalogueLoading() => const _CatalogueShimmer(),
            CatalogueEmpty() => const AppEmptyState(
              title: 'No products found',
              message: 'Try another category or check back soon.',
              icon: Icons.search_off,
            ),
            CatalogueError(:final message) => AppErrorState(
              message: message,
              onRetry: () => context.read<CatalogueCubit>().load(),
            ),
            CatalogueLoaded() => const _CatalogueScaffold(),
          };
        },
      ),
    );
  }
}

class _CatalogueScaffold extends StatelessWidget {
  const _CatalogueScaffold();

  @override
  Widget build(BuildContext context) {
    final pagePad = context.figPagePadding;
    return BlocBuilder<CatalogueCubit, CatalogueState>(
      builder: (context, state) {
        final loaded = state is CatalogueLoaded ? state : null;
        final selectedCategoryId = loaded?.selectedCategoryId;
        final products = loaded?.products ?? const <CatalogueProduct>[];
        return CustomScrollView(
          key: const PageStorageKey('shop-scroll'),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                pagePad.left,
                pagePad.top,
                pagePad.right,
                0,
              ),
              sliver: const SliverToBoxAdapter(child: _SearchRow()),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(
                  top: context.s(12),
                  bottom: context.s(16),
                ),
                child: const _CategoryStrip(),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                pagePad.left,
                0,
                pagePad.right,
                0,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate.fixed([
                  const _EditorialBanner(),
                  SizedBox(height: context.s(20)),
                  if (loaded != null)
                    _CatalogueSectionHeader(
                      loaded: loaded,
                      selectedCategoryId: selectedCategoryId,
                      productCount: products.length,
                    ),
                ]),
              ),
            ),
            if (loaded != null && products.isEmpty)
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: pagePad.left,
                  vertical: context.s(24),
                ),
                sliver: const SliverToBoxAdapter(
                  child: AppEmptyState(
                    title: 'Nothing in this category',
                    message: 'Try another category or explore all pieces.',
                    icon: Icons.chair_outlined,
                  ),
                ),
              )
            else if (products.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  pagePad.left,
                  context.s(14),
                  pagePad.right,
                  0,
                ),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = products[index];
                      return ProductCard(
                        key: ValueKey('${loaded?.sort}_${product.id}'),
                        product: product,
                        onTap: () =>
                            context.push('/shop/products/${product.id}'),
                      );
                    },
                    childCount: products.length,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: context.productCrossAxisCount,
                    mainAxisSpacing: context.s(14),
                    crossAxisSpacing: context.s(14),
                    mainAxisExtent: context.s(226),
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                pagePad.left,
                context.s(28),
                pagePad.right,
                pagePad.bottom + context.s(16),
              ),
              sliver: const SliverToBoxAdapter(
                child: _BespokeAndARServices(),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({required this.watchCartCount});

  final Stream<int> Function() watchCartCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.s(24),
        context.s(context.figHeightConstrained ? 8 : 14),
        context.s(20),
        context.s(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FigText('Shop', style: AppText.heading),
                SizedBox(height: context.s(4)),
                GestureDetector(
                  onTap: () => context.push('/shop/branch'),
                  child: BlocBuilder<ShopBranchCubit, ShopBranch>(
                    bloc: sl<ShopBranchCubit>(),
                    builder: (context, branch) {
                      return Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.s(8),
                          vertical: context.s(3),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(context.s(6)),
                          border: Border.all(
                            color: AppColors.line.withOpacity(0.8),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.location_solid,
                              size: context.s(11),
                              color: AppColors.brass,
                            ),
                            SizedBox(width: context.s(4)),
                            FigText(
                              '${branch.label} Showroom',
                              style: AppText.caption.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                              color: AppColors.ink,
                            ),
                            SizedBox(width: context.s(2)),
                            Icon(
                              CupertinoIcons.chevron_down,
                              size: context.s(9),
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: context.s(8)),
          _CartButton(watchCartCount: watchCartCount),
        ],
      ),
    );
  }
}

class _CartButton extends StatefulWidget {
  const _CartButton({required this.watchCartCount});

  final Stream<int> Function() watchCartCount;

  @override
  State<_CartButton> createState() => _CartButtonState();
}

class _CartButtonState extends State<_CartButton> {
  int _count = 0;
  GoRouter? _router;
  StreamSubscription<int>? _cartCount;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (!identical(_router, router)) {
      _router?.routerDelegate.removeListener(_followCart);
      _router = router;
      router.routerDelegate.addListener(_followCart);
      _followCart();
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_followCart);
    _cartCount?.cancel();
    super.dispose();
  }

  void _followCart() {
    _cartCount?.cancel();
    _cartCount = widget.watchCartCount().listen((count) {
      if (!mounted || count == _count) return;
      setState(() => _count = count);
    });
  }

  @override
  Widget build(BuildContext context) {
    final badge = context.s(16);
    return Semantics(
      button: true,
      label: 'Cart, $_count',
      excludeSemantics: true,
      child: IconButton(
        tooltip: 'Cart',
        onPressed: () => context.push('/cart'),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tight(Size.square(context.s(44))),
        icon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: context.s(44),
              height: context.s(44),
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.bag,
                color: AppColors.ink,
                size: context.s(20),
              ),
            ),
            if (_count > 0)
              Positioned(
                right: -context.s(2),
                top: -context.s(2),
                child: Container(
                  constraints: BoxConstraints(minWidth: badge, minHeight: badge),
                  padding: EdgeInsets.symmetric(horizontal: context.s(4)),
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(badge),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$_count',
                    style: AppText.caption2.copyWith(
                      color: AppColors.white,
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(context.s(12)),
        border: Border.all(color: AppColors.line.withOpacity(0.7)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => context.push('/shop/search'),
              borderRadius: BorderRadius.circular(context.s(12)),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(14),
                  vertical: context.s(11),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.search,
                      size: context.s(16),
                      color: AppColors.muted,
                    ),
                    SizedBox(width: context.s(10)),
                    const Expanded(
                      child: FigText(
                        'Search furniture, lighting, decor…',
                        style: AppText.caption,
                        color: AppColors.muted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: 1,
            height: context.s(20),
            color: AppColors.line,
          ),
          InkWell(
            onTap: () => context.push('/shop/filters'),
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(context.s(12)),
              bottomRight: Radius.circular(context.s(12)),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.s(14),
                vertical: context.s(11),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.slider_horizontal_3,
                    size: context.s(15),
                    color: AppColors.ink,
                  ),
                  SizedBox(width: context.s(6)),
                  const FigText('Filter', style: AppText.label),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<CatalogueCubit, CatalogueState, (String?, int)>(
      selector: (state) => state is CatalogueLoaded
          ? (state.selectedCategoryId, state.categories.length)
          : (null, 0),
      builder: (context, selected) {
        final selectedCategoryId = selected.$1;
        final loaded = context.read<CatalogueCubit>().state;
        if (loaded is! CatalogueLoaded) return const SizedBox.shrink();
        final tabs = [
          _CategoryChip(
            label: 'All',
            selected: selectedCategoryId == null,
            onTap: () => context.read<CatalogueCubit>().selectCategory(null),
          ),
          ...loaded.categories.map(
            (category) => _CategoryChip(
              label: category.name,
              selected: selectedCategoryId == category.id,
              onTap: () =>
                  context.read<CatalogueCubit>().selectCategory(category.id),
            ),
          ),
        ];
        return SingleChildScrollView(
          key: const PageStorageKey('shop-categories'),
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: context.figPagePadding.left),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) SizedBox(width: context.s(8)),
                tabs[i],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: context.s(16),
          vertical: context.s(8),
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.canvas,
          borderRadius: BorderRadius.circular(context.s(20)),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.line.withOpacity(0.8),
          ),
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

/// Curated editorial hero banner for high-end aesthetics
class _EditorialBanner extends StatelessWidget {
  const _EditorialBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: context.s(145),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(context.s(16)),
        image: const DecorationImage(
          image: AssetImage('assets/showcase/show_minimal_cover.jpg'),
          fit: BoxFit.cover,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Gradient scrim for text readability
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withOpacity(0.78),
                    Colors.black.withOpacity(0.35),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: context.s(18),
            top: context.s(18),
            bottom: context.s(18),
            right: context.s(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(8),
                    vertical: context.s(3),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brass.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(context.s(4)),
                  ),
                  child: Text(
                    'CURATED LIVING',
                    style: AppText.caption2.copyWith(
                      color: AppColors.white,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: context.s(6)),
                Text(
                  'The Minimalist Edit',
                  style: AppText.screenTitle.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: context.s(2)),
                Text(
                  'European oak, spun brass & pure linen.',
                  style: AppText.caption.copyWith(
                    color: AppColors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogueSectionHeader extends StatelessWidget {
  const _CatalogueSectionHeader({
    required this.loaded,
    required this.selectedCategoryId,
    required this.productCount,
  });

  final CatalogueLoaded loaded;
  final String? selectedCategoryId;
  final int productCount;

  @override
  Widget build(BuildContext context) {
    final categoryTitle = selectedCategoryId == null
        ? 'All Pieces'
        : loaded.categories
            .firstWhere(
              (c) => c.id == selectedCategoryId,
              orElse: () => const CatalogueCategory(id: '', name: 'Pieces'),
            )
            .name;

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: FigText(
                  categoryTitle,
                  style: AppText.title.copyWith(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: context.s(6)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(7),
                  vertical: context.s(2),
                ),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(context.s(10)),
                ),
                child: Text(
                  '$productCount',
                  style: AppText.caption2.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: context.s(8)),
        GestureDetector(
          onTap: () => context.push('/shop/filters'),
          child: Row(
            children: [
              if (loaded.sort != CatalogueSort.featured ||
                  loaded.onlyInStock ||
                  loaded.salesModeFilter != null) ...[
                Container(
                  width: context.s(6),
                  height: context.s(6),
                  decoration: const BoxDecoration(
                    color: AppColors.brass,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: context.s(5)),
              ],
              Text(
                'Sort & Filter',
                style: AppText.caption.copyWith(
                  color: AppColors.brass,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: context.s(2)),
              Icon(
                CupertinoIcons.chevron_right,
                size: context.s(11),
                color: AppColors.brass,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _availabilityLabel(CatalogueProduct product) {
  return switch (product.salesMode) {
    SalesMode.fixedPrice => 'Ready stock',
    SalesMode.madeToOrder => 'Made to order',
    SalesMode.quotationOnly => 'Bespoke',
  };
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final CatalogueProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = context.s(14.0);
    final isQuoteOnly =
        product.salesMode == SalesMode.quotationOnly ||
        product.priceMinor == null;
    final price = product.priceMinor == null
        ? 'Quote on request'
        : MoneyFormatter.format(
            Money(minorUnits: product.priceMinor!, currency: product.currency),
          );

    final badgeLabel = _availabilityLabel(product);

    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: AppColors.line.withOpacity(0.65)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Image Container ───
            Stack(
              children: [
                Container(
                  height: context.s(124.0),
                  width: double.infinity,
                  color: AppColors.canvas,
                  child: ProductArtwork(
                    imageHint: product.imageHint,
                    imageUrl: product.primaryImageUrl,
                    fit: BoxFit.cover,
                  ),
                ),
                // Top-left status badge
                Positioned(
                  top: context.s(8),
                  left: context.s(8),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.s(6),
                      vertical: context.s(2.5),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(context.s(4)),
                    ),
                    child: Text(
                      badgeLabel.toUpperCase(),
                      style: AppText.caption2.copyWith(
                        fontSize: 9,
                        letterSpacing: 0.5,
                        fontWeight: FontWeight.w600,
                        color: product.canAddToCart
                            ? AppColors.ink
                            : AppColors.brass,
                      ),
                    ),
                  ),
                ),
                // Top-right save heart
                Positioned(
                  top: context.s(6),
                  right: context.s(6),
                  child: _SaveControl(productId: product.id),
                ),
              ],
            ),
            // ─── Content ───
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.s(10),
                context.s(8),
                context.s(10),
                context.s(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Name
                  SizedBox(
                    height: 18 * MediaQuery.textScalerOf(context).scale(1) * 2,
                    child: FigText(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: context.s(6)),
                  // Price and CTA / Request Quote
                  if (isQuoteOnly)
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => context.push(
                              '/enquiry?productId=${product.id}',
                            ),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.s(8),
                                vertical: context.s(5),
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.brass,
                                borderRadius: BorderRadius.circular(
                                  context.s(6),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    CupertinoIcons.doc_text,
                                    size: context.s(11),
                                    color: AppColors.white,
                                  ),
                                  SizedBox(width: context.s(4)),
                                  Text(
                                    'Request quote',
                                    style: AppText.caption2.copyWith(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            price,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.label.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        Container(
                          width: context.s(24),
                          height: context.s(24),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            CupertinoIcons.arrow_right,
                            size: context.s(11),
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogueShimmer extends StatelessWidget {
  const _CatalogueShimmer();

  @override
  Widget build(BuildContext context) {
    final pagePad = context.figPagePadding;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        pagePad.left,
        pagePad.top,
        pagePad.right,
        context.s(24),
      ),
      children: [
        const AppShimmer(child: ShimmerBox(height: 44, radius: 12)),
        SizedBox(height: context.s(12)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) SizedBox(width: context.s(8)),
                const AppShimmer(
                  child: ShimmerBox(width: 82, height: 34, radius: 20),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: context.s(16)),
        const AppShimmer(child: ShimmerBox(height: 145, radius: 16)),
        SizedBox(height: context.s(20)),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: context.s(12),
            crossAxisSpacing: context.s(12),
            childAspectRatio: 0.72,
          ),
          itemCount: 4,
          itemBuilder: (context, index) => const AppShimmer(
            child: ShimmerBox(height: 220, radius: 12),
          ),
        ),
      ],
    );
  }
}

class _SaveControl extends StatelessWidget {
  const _SaveControl({required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<FavouritesCubit, Set<String>, bool>(
      selector: (ids) => ids.contains(productId),
      builder: (context, saved) {
        return Material(
          color: AppColors.surface.withOpacity(0.92),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () async {
              final err = await context.read<FavouritesCubit>().toggle(productId);
              if (err != null && context.mounted) {
                RakToast.error(context, err);
              }
            },
            child: SizedBox(
              width: context.s(28),
              height: context.s(28),
              child: Icon(
                saved ? Icons.favorite : Icons.favorite_border,
                color: saved ? AppColors.logoRed : AppColors.muted,
                size: context.s(15),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Rich, editorial cards for bespoke joinery and material studio
class _BespokeAndARServices extends StatelessWidget {
  const _BespokeAndARServices();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Custom Furniture Banner
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(context.s(16)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(context.s(14)),
            border: Border.all(color: AppColors.line.withOpacity(0.7)),
          ),
          child: Row(
            children: [
              Container(
                width: context.s(44),
                height: context.s(44),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(context.s(10)),
                ),
                child: Icon(
                  CupertinoIcons.pencil_outline,
                  color: AppColors.brass,
                  size: context.s(20),
                ),
              ),
              SizedBox(width: context.s(14)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FigText(
                      'Bespoke & Custom Furniture',
                      style: AppText.label,
                    ),
                    SizedBox(height: context.s(2)),
                    FigText(
                      'Get custom joinery sized to your room dimensions.',
                      style: AppText.caption,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
              SizedBox(width: context.s(8)),
              InkWell(
                onTap: () => context.push('/enquiry'),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(12),
                    vertical: context.s(8),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(context.s(8)),
                  ),
                  child: Text(
                    'Enquire',
                    style: AppText.caption2.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.s(12)),
        // Sales Kit Banner
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(context.s(16)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(context.s(14)),
            border: Border.all(color: AppColors.line.withOpacity(0.7)),
          ),
          child: Row(
            children: [
              Container(
                width: context.s(44),
                height: context.s(44),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(context.s(10)),
                ),
                child: Icon(
                  CupertinoIcons.square_stack_3d_up,
                  color: AppColors.ink,
                  size: context.s(20),
                ),
              ),
              SizedBox(width: context.s(14)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FigText(
                      'Materials & Finishes Catalogue',
                      style: AppText.label,
                    ),
                    SizedBox(height: context.s(2)),
                    FigText(
                      'Explore architectural finishes, veneers & swatches.',
                      style: AppText.caption,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
              SizedBox(width: context.s(8)),
              InkWell(
                onTap: () => context.push('/sales-kit'),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.s(12),
                    vertical: context.s(8),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(context.s(8)),
                  ),
                  child: Text(
                    'Explore',
                    style: AppText.caption2.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
