import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/money.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/features/services/domain/entities/interior_service.dart';
import 'package:rak_customer/features/services/presentation/cubit/service_list_cubit.dart';
import 'package:rak_customer/features/showcase/domain/entities/showcase_project.dart';
import 'package:rak_customer/features/showcase/presentation/cubit/showcase_list_cubit.dart';
import 'package:rak_customer/shared/formatters/money_formatter.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/product_artwork.dart';
import 'package:rak_customer/shared/widgets/rak_photo.dart';

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: FigText(
            title,
            style: AppText.label.copyWith(fontSize: 15),
          ),
        ),
        if (actionLabel != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(context.s(8)),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.s(4),
                vertical: context.s(2),
              ),
              child: Row(
                children: [
                  FigText(
                    actionLabel!,
                    style: AppText.caption.copyWith(
                      color: AppColors.brass,
                      fontWeight: FontWeight.w600,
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
          ),
      ],
    );
  }
}

class FeaturedWorkSection extends StatefulWidget {
  const FeaturedWorkSection({super.key});

  @override
  State<FeaturedWorkSection> createState() => _FeaturedWorkSectionState();
}

class _FeaturedWorkSectionState extends State<FeaturedWorkSection> {
  late final ShowcaseListCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<ShowcaseListCubit>()..load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShowcaseListCubit, ShowcaseListState>(
      bloc: _cubit,
      builder: (context, state) {
        if (state is ShowcaseListLoading) {
          return const ShimmerHorizontalRail(height: 196, cardWidth: 260);
        }
        if (state is! ShowcaseListLoaded || state.projects.isEmpty) {
          return const SizedBox.shrink();
        }
        final items = state.projects;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HomeSectionHeader(
              title: 'Finished Residences',
              actionLabel: 'View all',
              onAction: () => context.go('/showcase'),
            ),
            SizedBox(height: context.s(2)),
            const FigText(
              'Curated living spaces crafted across Kerala & UAE.',
              style: AppText.caption,
              color: AppColors.muted,
            ),
            SizedBox(height: context.s(14)),
            SizedBox(
              height: context.s(200),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.zero,
                itemCount: items.length,
                separatorBuilder: (_, _) => SizedBox(width: context.s(14)),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return SizedBox(
                    width: context.s(260),
                    child: _ShowcaseCard(
                      item: item,
                      onTap: () => context.push('/showcase/${item.id}'),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: context.s(22)),
          ],
        );
      },
    );
  }
}

class _ShowcaseCard extends StatelessWidget {
  const _ShowcaseCard({required this.item, required this.onTap});

  final ShowcaseProject item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = context.s(14.0);
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: AppColors.line.withValues(alpha: 0.7)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RakPhoto(asset: item.coverAsset, height: 124, radius: 0),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(12),
                  vertical: context.s(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FigText(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: context.s(2)),
                    FigText(
                      '${item.styleLabel} · ${item.locationLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeaturedProductsSection extends StatefulWidget {
  const FeaturedProductsSection({super.key});

  @override
  State<FeaturedProductsSection> createState() =>
      _FeaturedProductsSectionState();
}

class _FeaturedProductsSectionState extends State<FeaturedProductsSection> {
  late final CatalogueCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<CatalogueCubit>()..load(includeCategories: false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogueCubit, CatalogueState>(
      bloc: _cubit,
      builder: (context, state) {
        if (state is CatalogueLoading) {
          return const ShimmerHorizontalRail(height: 204, cardWidth: 170);
        }
        if (state is! CatalogueLoaded) return const SizedBox.shrink();
        final products = state.products.take(5).toList();
        if (products.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HomeSectionHeader(
              title: 'Curated Collection',
              actionLabel: 'View collection',
              onAction: () => context.go('/shop'),
            ),
            SizedBox(height: context.s(2)),
            const FigText(
              'Handcrafted furniture & timeless home accents.',
              style: AppText.caption,
              color: AppColors.muted,
            ),
            SizedBox(height: context.s(14)),
            SizedBox(
              height: context.s(204),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.zero,
                itemCount: products.length,
                separatorBuilder: (_, _) => SizedBox(width: context.s(12)),
                itemBuilder: (context, index) {
                  final product = products[index];
                  return SizedBox(
                    width: context.s(170),
                    child: _FeaturedProductTile(
                      product: product,
                      onTap: () =>
                          context.push('/shop/products/${product.id}'),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: context.s(22)),
          ],
        );
      },
    );
  }
}

class _FeaturedProductTile extends StatelessWidget {
  const _FeaturedProductTile({required this.product, required this.onTap});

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

    final specsRaw = product.specs.trim();
    final specsLabel = specsRaw.isEmpty
        ? null
        : (RegExp(r'^\d+$').hasMatch(specsRaw)
              ? 'Qty: $specsRaw'
              : 'Unit: $specsRaw');
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: AppColors.line.withValues(alpha: 0.7)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: context.s(108),
              width: double.infinity,
              color: AppColors.canvas,
              child: ProductArtwork(
                imageHint: product.imageHint,
                imageUrl: product.primaryImageUrl,
                fit: BoxFit.cover,
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  context.s(10),
                  context.s(8),
                  context.s(10),
                  context.s(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FigText(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                    if (specsLabel != null) ...[
                      SizedBox(height: context.s(2)),
                      Text(
                        specsLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption2.copyWith(
                          color: AppColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                    SizedBox(height: context.s(4)),
                    if (isQuoteOnly)
                      Text(
                        'Request quote',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption2.copyWith(
                          color: AppColors.brass,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else
                      Text(
                        price,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeServicesSection extends StatefulWidget {
  const HomeServicesSection({super.key});

  @override
  State<HomeServicesSection> createState() => _HomeServicesSectionState();
}

class _HomeServicesSectionState extends State<HomeServicesSection> {
  late final ServiceListCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<ServiceListCubit>()..load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServiceListCubit, ServiceListState>(
      bloc: _cubit,
      builder: (context, state) {
        if (state is ServiceListLoading) {
          return const ShimmerHorizontalRail(height: 184, cardWidth: 195);
        }
        if (state is! ServiceListLoaded || state.services.isEmpty) {
          return const SizedBox.shrink();
        }
        final items = state.services;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HomeSectionHeader(
              title: 'Interior Expertise',
              actionLabel: 'View all',
              onAction: () => context.push('/services'),
            ),
            SizedBox(height: context.s(2)),
            const FigText(
              'Turnkey design and factory craftsmanship under one roof.',
              style: AppText.caption,
              color: AppColors.muted,
            ),
            SizedBox(height: context.s(14)),
            SizedBox(
              height: context.s(184),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                itemCount: items.length,
                separatorBuilder: (_, _) => SizedBox(width: context.s(12)),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return SizedBox(
                    width: context.s(195),
                    child: _ServiceTile(
                      item: item,
                      onTap: () => context.push('/services/${item.id}'),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: context.s(22)),
          ],
        );
      },
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.item, required this.onTap});

  final InteriorService item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = context.s(14.0);
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: AppColors.line.withValues(alpha: 0.7)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RakPhoto(asset: item.heroAsset, height: 96, radius: 0),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.s(12),
                  vertical: context.s(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FigText(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: context.s(2)),
                    FigText(
                      item.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
