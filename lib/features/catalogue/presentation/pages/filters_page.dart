import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_button.dart';
import 'package:rak_customer/shared/widgets/rak_page.dart';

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

  void _leave() => context.canPop() ? context.pop() : context.go('/shop');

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
      titleStyle: AppText.title.copyWith(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
      ),
      onBack: _leave,
      bottomBar: _FiltersBottomBar(
        count: count,
        hasActive: hasActive,
        onReset: () {
          sl<CatalogueCubit>().resetFilters();
          _leave();
        },
        onApply: () {
          sl<CatalogueCubit>().applyFilters(
            sort: _sort,
            onlyInStock: _onlyInStock,
            salesModeFilter: _salesMode,
            clearSalesMode: _salesMode == null,
          );
          _leave();
        },
      ),
      child: ListView(
        padding: context.figPagePadding,
        children: [
          _SectionHeading('Sort by'),
          SizedBox(height: context.s(10)),
          _CardBox(
            child: Column(
              children: [
                _SortRow('Featured', _sort == CatalogueSort.featured, () => setState(() => _sort = CatalogueSort.featured)),
                const Divider(height: 1, color: AppColors.line),
                _SortRow('Price: Low to High', _sort == CatalogueSort.priceLowToHigh, () => setState(() => _sort = CatalogueSort.priceLowToHigh)),
                const Divider(height: 1, color: AppColors.line),
                _SortRow('Price: High to Low', _sort == CatalogueSort.priceHighToLow, () => setState(() => _sort = CatalogueSort.priceHighToLow)),
                const Divider(height: 1, color: AppColors.line),
                _SortRow('Name: A–Z', _sort == CatalogueSort.nameAZ, () => setState(() => _sort = CatalogueSort.nameAZ)),
              ],
            ),
          ),
          SizedBox(height: context.s(20)),
          _SectionHeading('Availability'),
          SizedBox(height: context.s(10)),
          _CardBox(
            padding: EdgeInsets.symmetric(horizontal: context.s(16), vertical: context.s(12)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FigText('In stock only', style: AppText.caption.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink), color: AppColors.ink),
                      SizedBox(height: context.s(2)),
                      FigText('Hide pieces currently out of stock', style: AppText.caption2.copyWith(fontSize: 11), color: AppColors.muted),
                    ],
                  ),
                ),
                CupertinoSwitch(
                  value: _onlyInStock,
                  activeTrackColor: AppColors.brass,
                  onChanged: (v) => setState(() => _onlyInStock = v),
                ),
              ],
            ),
          ),
          SizedBox(height: context.s(20)),
          _SectionHeading('Purchase type'),
          SizedBox(height: context.s(10)),
          Wrap(
            spacing: context.s(8),
            runSpacing: context.s(8),
            children: [
              _FilterChip('All', _salesMode == null, () => setState(() => _salesMode = null)),
              _FilterChip('Ready to buy', _salesMode == SalesMode.fixedPrice, () => setState(() => _salesMode = SalesMode.fixedPrice)),
              _FilterChip('Made to order', _salesMode == SalesMode.madeToOrder, () => setState(() => _salesMode = SalesMode.madeToOrder)),
              _FilterChip('Quote only', _salesMode == SalesMode.quotationOnly, () => setState(() => _salesMode = SalesMode.quotationOnly)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => FigText(
    text,
    style: AppText.label.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
    color: AppColors.ink,
  );
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(context.s(16)),
      border: Border.all(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class _FiltersBottomBar extends StatelessWidget {
  const _FiltersBottomBar({required this.count, required this.hasActive, required this.onReset, required this.onApply});
  final int count;
  final bool hasActive;
  final VoidCallback onReset;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line))),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(context.s(20), context.s(12), context.s(20), context.s(12)),
        child: Row(
          children: [
            Expanded(child: RakButton(label: 'Reset', style: RakButtonStyle.secondary, onPressed: hasActive ? onReset : null)),
            SizedBox(width: context.s(12)),
            Expanded(flex: 2, child: RakButton(label: count > 0 ? 'Show $count results' : 'Show results', onPressed: onApply)),
          ],
        ),
      ),
    ),
  );
}

class _SortRow extends StatelessWidget {
  const _SortRow(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: context.s(14), vertical: context.s(13)),
      child: Row(
        children: [
          Expanded(child: FigText(label, style: AppText.body.copyWith(fontSize: 12.5, fontWeight: selected ? FontWeight.w600 : FontWeight.w400), color: AppColors.ink)),
          Icon(selected ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle, size: context.s(18), color: selected ? AppColors.brass : AppColors.line),
        ],
      ),
    ),
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: EdgeInsets.symmetric(horizontal: context.s(14), vertical: context.s(9)),
      decoration: BoxDecoration(
        color: selected ? AppColors.ink : AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: selected ? AppColors.ink : AppColors.line),
      ),
      child: FigText(label, style: AppText.caption.copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.w500), color: selected ? AppColors.white : AppColors.ink),
    ),
  );
}
