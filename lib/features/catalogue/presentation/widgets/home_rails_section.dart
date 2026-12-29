import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/features/services/presentation/cubit/service_list_cubit.dart';
import 'package:rak_customer/features/showcase/presentation/cubit/showcase_list_cubit.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';

const _residenceDummy = [
  'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=700&q=80',
  'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=700&q=80',
  'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=700&q=80',
];
const _productDummy = [
  'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=700&q=80',
  'https://images.unsplash.com/photo-1615873968403-89e068629265?auto=format&fit=crop&w=700&q=80',
  'https://images.unsplash.com/photo-1595428774223-ef52624120d2?auto=format&fit=crop&w=700&q=80',
  'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=700&q=80',
];
const _serviceDummy = [
  'https://images.unsplash.com/photo-1618221195710-dd6b41faaea6?auto=format&fit=crop&w=700&q=80',
  'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=700&q=80',
  'https://images.unsplash.com/photo-1615873968403-89e068629265?auto=format&fit=crop&w=700&q=80',
];

class _SmartPhoto extends StatelessWidget {
  const _SmartPhoto({required this.source, required this.fallbackUrl, required this.height});
  final String? source;
  final String fallbackUrl;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.network(
      fallbackUrl,
      height: context.s(height),
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(color: AppColors.soft, child: SizedBox(height: context.s(height), width: double.infinity)),
    );
    final src = source?.trim() ?? '';
    if (src.isEmpty) return fallback;
    if (src.startsWith('http')) {
      return Image.network(src, height: context.s(height), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);
    }
    return Image.asset(src, height: context.s(height), width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);
  }
}

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({super.key, required this.title, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: FigText(title, style: AppText.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink), color: AppColors.ink)),
      if (actionLabel != null && onAction != null)
        InkWell(
          onTap: onAction,
          borderRadius: BorderRadius.circular(context.s(8)),
          child: Row(
            children: [
              FigText(actionLabel!, style: AppText.caption2.copyWith(fontSize: 11, color: AppColors.brass, fontWeight: FontWeight.w600)),
              SizedBox(width: context.s(2)),
              Icon(CupertinoIcons.chevron_right, size: context.s(10), color: AppColors.brass),
            ],
          ),
        ),
    ],
  );
}

class FeaturedWorkSection extends StatefulWidget {
  const FeaturedWorkSection({super.key});
  @override
  State<FeaturedWorkSection> createState() => _FeaturedWorkSectionState();
}

class _FeaturedWorkSectionState extends State<FeaturedWorkSection> {
  late final ShowcaseListCubit _cubit = sl<ShowcaseListCubit>()..load();
  @override
  Widget build(BuildContext context) => BlocBuilder<ShowcaseListCubit, ShowcaseListState>(
    bloc: _cubit,
    builder: (context, state) {
      if (state is ShowcaseListLoading) return const _RailSectionShimmer(height: 186, cardWidth: 244);
      if (state is! ShowcaseListLoaded || state.projects.isEmpty) return const SizedBox.shrink();
      return _RailSection(
        title: 'Finished Residences',
        subtitle: 'Curated living spaces crafted across Kerala & UAE.',
        actionLabel: 'View all',
        onAction: () => context.go('/showcase'),
        height: 186,
        children: [
          for (var i = 0; i < state.projects.length; i++)
            _CardTile(
              width: 244,
              onTap: () => context.push('/showcase/${state.projects[i].id}'),
              image: _SmartPhoto(source: state.projects[i].coverAsset, fallbackUrl: _residenceDummy[i % _residenceDummy.length], height: 118),
              title: state.projects[i].title,
              meta: '${state.projects[i].styleLabel} · ${state.projects[i].locationLabel}',
            ),
        ],
      );
    },
  );
}

class FeaturedProductsSection extends StatefulWidget {
  const FeaturedProductsSection({super.key});
  @override
  State<FeaturedProductsSection> createState() => _FeaturedProductsSectionState();
}

class _FeaturedProductsSectionState extends State<FeaturedProductsSection> {
  late final CatalogueCubit _cubit = sl<CatalogueCubit>()..load(includeCategories: false);
  @override
  Widget build(BuildContext context) => BlocBuilder<CatalogueCubit, CatalogueState>(
    bloc: _cubit,
    builder: (context, state) {
      if (state is CatalogueLoading) return const _RailSectionShimmer(height: 186, cardWidth: 244);
      if (state is! CatalogueLoaded || state.products.isEmpty) return const SizedBox.shrink();
      final products = state.products.take(5).toList();
      return _RailSection(
        title: 'Curated Collection',
        subtitle: 'Handcrafted furniture & timeless home accents.',
        actionLabel: 'View collection',
        onAction: () => context.go('/shop'),
        height: 186,
        children: [
          for (var i = 0; i < products.length; i++)
            _ProductTile(product: products[i], fallbackUrl: _productDummy[i % _productDummy.length]),
        ],
      );
    },
  );
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product, required this.fallbackUrl});
  final CatalogueProduct product;
  final String fallbackUrl;

  @override
  Widget build(BuildContext context) {
    final desc = product.description.trim().isNotEmpty ? product.description.trim() : product.specs.trim();
    return _CardTile(
      width: 244,
      onTap: () => context.push('/shop/products/${product.id}'),
      image: _SmartPhoto(source: product.primaryImageUrl, fallbackUrl: fallbackUrl, height: 118),
      title: product.name,
      meta: desc,
    );
  }
}

class HomeServicesSection extends StatefulWidget {
  const HomeServicesSection({super.key});
  @override
  State<HomeServicesSection> createState() => _HomeServicesSectionState();
}

class _HomeServicesSectionState extends State<HomeServicesSection> {
  late final ServiceListCubit _cubit = sl<ServiceListCubit>()..load();
  @override
  Widget build(BuildContext context) => BlocBuilder<ServiceListCubit, ServiceListState>(
    bloc: _cubit,
    builder: (context, state) {
      if (state is ServiceListLoading) return const _RailSectionShimmer(height: 174, cardWidth: 190);
      if (state is! ServiceListLoaded || state.services.isEmpty) return const SizedBox.shrink();
      return _RailSection(
        title: 'Interior Expertise',
        subtitle: 'Turnkey design and factory craftsmanship under one roof.',
        actionLabel: 'View all',
        onAction: () => context.push('/services'),
        height: 174,
        children: [
          for (var i = 0; i < state.services.length; i++)
            _CardTile(
              width: 190,
              onTap: () => context.push('/services/${state.services[i].id}'),
              image: _SmartPhoto(source: state.services[i].heroAsset, fallbackUrl: _serviceDummy[i % _serviceDummy.length], height: 100),
              title: state.services[i].name,
              meta: state.services[i].tagline,
            ),
        ],
      );
    },
  );
}

class _RailSection extends StatelessWidget {
  const _RailSection({required this.title, required this.subtitle, required this.actionLabel, required this.onAction, required this.height, required this.children});
  final String title, subtitle, actionLabel;
  final VoidCallback onAction;
  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HomeSectionHeader(title: title, actionLabel: actionLabel, onAction: onAction),
      SizedBox(height: context.s(2)),
      FigText(subtitle, style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted),
      SizedBox(height: context.s(12)),
      SizedBox(
        height: context.s(height),
        child: ListView.separated(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: children.length, separatorBuilder: (_, _) => SizedBox(width: context.s(12)), itemBuilder: (_, i) => children[i]),
      ),
      SizedBox(height: context.s(22)),
    ],
  );
}

class _RailSectionShimmer extends StatelessWidget {
  const _RailSectionShimmer({required this.height, required this.cardWidth});
  final double height;
  final double cardWidth;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const AppShimmer(
        child: Row(
          children: [
            ShimmerBox(width: 150, height: 15, radius: 6),
            Spacer(),
            ShimmerBox(width: 56, height: 12, radius: 6),
          ],
        ),
      ),
      SizedBox(height: context.s(6)),
      const AppShimmer(child: ShimmerBox(width: 220, height: 10, radius: 5)),
      SizedBox(height: context.s(12)),
      ShimmerHorizontalRail(height: height, cardWidth: cardWidth),
      SizedBox(height: context.s(22)),
    ],
  );
}

class _CardTile extends StatelessWidget {
  const _CardTile({required this.width, required this.onTap, required this.image, required this.title, required this.meta});
  final double width;
  final VoidCallback onTap;
  final Widget image;
  final String title, meta;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: context.s(width),
    child: Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.s(14)), side: const BorderSide(color: AppColors.line)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            image,
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.s(11), vertical: context.s(8)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FigText(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink),
                    SizedBox(height: context.s(2)),
                    FigText(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption2.copyWith(fontSize: 10.5), color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
