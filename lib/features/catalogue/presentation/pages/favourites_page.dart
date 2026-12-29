import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_layout.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/auth/presentation/cubit/session_cubit.dart';
import 'package:rak_customer/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/favourites_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/pages/catalogue_page.dart';
import 'package:rak_customer/shared/widgets/app_empty_state.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_shimmer.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

class FavouritesPage extends StatelessWidget {
  const FavouritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final favCubit = context.read<FavouritesCubit>()..load();
    final session = context.watch<SessionCubit>().state;
    final accountId =
        session is SessionAuthenticated ? session.account.id : null;
    return BlocProvider(
      create: (_) => sl<CartCubit>()..load(accountId: accountId),
      child: BlocBuilder<ShopBranchCubit, ShopBranch>(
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
                titleStyle: AppText.title.copyWith(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                ),
                onBack: () =>
                    context.canPop() ? context.pop() : context.go('/shop'),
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
                    ? _FavouriteGrid(
                        products: wishlistItems,
                        accountId: accountId,
                      )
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
                                      .where((p) => ids.contains(p.id))
                                      .toList(),
                                  accountId: accountId,
                                ),
                            };
                          },
                        ),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FavouriteGrid extends StatelessWidget {
  const _FavouriteGrid({required this.products, this.accountId});

  final List<CatalogueProduct> products;
  final String? accountId;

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
        mainAxisExtent: context.s(242),
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          key: ValueKey(product.id),
          product: product,
          accountId: accountId,
          enableCartStepper: true,
          priceColor: AppColors.success,
          onTap: () async {
            await context.push('/shop/products/${product.id}');
            if (context.mounted) {
              context.read<CartCubit>().load(
                accountId: accountId,
                silent: true,
              );
            }
          },
        );
      },
    );
  }
}
