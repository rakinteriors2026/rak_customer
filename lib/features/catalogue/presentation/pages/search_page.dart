import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/shop_branch_cubit.dart';
import 'package:rak_customer/shared/widgets/app_empty_state.dart';
import 'package:rak_customer/shared/widgets/app_error_state.dart';
import 'package:rak_customer/shared/widgets/app_loading.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/product_artwork.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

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
            titleStyle: AppText.title.copyWith(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/shop'),
            child: Padding(
              padding: context.figPagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SearchField(onChanged: (v) => _query.value = v),
                  SizedBox(height: context.s(14)),
                  Expanded(
                    child: BlocBuilder<CatalogueCubit, CatalogueState>(
                      buildWhen: (prev, curr) =>
                          prev.runtimeType != curr.runtimeType,
                      builder: (context, state) => switch (state) {
                        CatalogueLoading() => const AppLoading(),
                        CatalogueEmpty() => const AppEmptyState(
                          title: 'No products found',
                          message:
                              'The catalogue is empty right now. Please try again later.',
                          icon: Icons.search_off,
                        ),
                        CatalogueError(:final message) => AppErrorState(
                          message: message,
                          onRetry: () => context.read<CatalogueCubit>().load(),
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
                                          (p) => p.name
                                              .toLowerCase()
                                              .contains(needle),
                                        )
                                        .toList();
                              if (products.isEmpty) {
                                return const AppEmptyState(
                                  title: 'No matches yet',
                                  message:
                                      'Try a different keyword or browse all pieces.',
                                  icon: Icons.search_off,
                                );
                              }
                              return Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(
                                    context.s(16),
                                  ),
                                  border: Border.all(color: AppColors.line),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ListView.separated(
                                  itemCount: products.length,
                                  separatorBuilder: (_, _) => const Divider(
                                    height: 1,
                                    color: AppColors.line,
                                  ),
                                  itemBuilder: (context, index) => Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: context.s(14),
                                    ),
                                    child: _SearchResult(
                                      product: products[index],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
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

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(context.s(12)),
        border: Border.all(color: AppColors.line),
      ),
      child: TextField(
        autofocus: true,
        style: AppText.caption.copyWith(fontSize: 13, color: AppColors.ink),
        decoration: InputDecoration(
          hintText: 'Search furniture, finishes, decor…',
          hintStyle: AppText.caption.copyWith(
            fontSize: 12.5,
            color: AppColors.subtle,
          ),
          filled: false,
          fillColor: Colors.transparent,
          prefixIcon: Icon(
            CupertinoIcons.search,
            size: context.s(16),
            color: AppColors.brass,
          ),
          prefixIconConstraints: BoxConstraints(
            minWidth: context.s(40),
            minHeight: context.s(40),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: context.s(12),
            vertical: context.s(12),
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class _SearchResult extends StatelessWidget {
  const _SearchResult({required this.product});

  final CatalogueProduct product;

  @override
  Widget build(BuildContext context) {
    final thumb = context.s(54);
    final rawSpec = product.specs.trim();
    final specLabel = rawSpec.isEmpty
        ? 'View details'
        : (RegExp(r'^\d+$').hasMatch(rawSpec) ? 'Qty: $rawSpec' : rawSpec);
    return InkWell(
      onTap: () => context.push('/shop/products/${product.id}'),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.s(11)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(context.s(10)),
              child: ColoredBox(
                color: AppColors.soft,
                child: SizedBox(
                  width: thumb,
                  height: thumb,
                  child: ProductArtwork(
                    imageHint: product.imageHint,
                    imageUrl: product.primaryImageUrl,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            SizedBox(width: context.s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FigText(
                    product.name,
                    style: AppText.caption.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                    color: AppColors.ink,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: context.s(2)),
                  FigText(
                    specLabel,
                    style: AppText.caption2.copyWith(fontSize: 11),
                    color: AppColors.muted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: context.s(13),
              color: AppColors.subtle,
            ),
          ],
        ),
      ),
    );
  }
}
