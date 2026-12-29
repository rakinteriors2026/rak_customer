import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/di/injection.dart';
import 'package:rak_customer/core/theme/app_colors.dart';
import 'package:rak_customer/core/theme/app_scale.dart';
import 'package:rak_customer/core/theme/app_spacing.dart';
import 'package:rak_customer/core/theme/app_text.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/presentation/cubit/catalogue_cubit.dart';
import 'package:rak_customer/shared/widgets/fig_text.dart';
import 'package:rak_customer/shared/widgets/rak_text_field.dart';

class ProductPickerField extends StatefulWidget {
  const ProductPickerField({
    super.key,
    required this.selectedProduct,
    required this.enabled,
    required this.onChanged,
    this.initialProductId,
  });

  final CatalogueProduct? selectedProduct;
  final bool enabled;
  final ValueChanged<CatalogueProduct?> onChanged;
  final String? initialProductId;

  @override
  State<ProductPickerField> createState() => _ProductPickerFieldState();
}

class _ProductPickerFieldState extends State<ProductPickerField> {
  late final CatalogueCubit _catalogue;
  bool _seededInitial = false;

  @override
  void initState() {
    super.initState();
    _catalogue = sl<CatalogueCubit>()..load(includeCategories: false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CatalogueCubit, CatalogueState>(
      bloc: _catalogue,
      listener: (context, state) {
        if (!_seededInitial &&
            widget.initialProductId != null &&
            widget.selectedProduct == null &&
            state is CatalogueLoaded) {
          _seededInitial = true;
          final match = state.allProducts
              .where((p) => p.id == widget.initialProductId)
              .firstOrNull;
          if (match != null) widget.onChanged(match);
        }
      },
      builder: (context, state) {
        final products = state is CatalogueLoaded
            ? state.allProducts
            : const <CatalogueProduct>[];
        final selected = widget.selectedProduct;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FigText(
              'Product (optional)',
              style: AppText.caption.copyWith(fontWeight: FontWeight.w500),
              color: AppColors.ink,
            ),
            SizedBox(height: context.s(6)),
            InkWell(
              onTap: !widget.enabled
                  ? null
                  : () => _openPicker(context, products),
              borderRadius: BorderRadius.circular(context.s(12)),
              child: InputDecorator(
                isEmpty: selected == null,
                decoration: InputDecoration(
                  hintText: 'Select a product (optional)',
                  suffixIcon: selected != null && widget.enabled
                      ? IconButton(
                          onPressed: () => widget.onChanged(null),
                          icon: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: context.s(18),
                            color: AppColors.muted,
                          ),
                        )
                      : Icon(
                          CupertinoIcons.chevron_down,
                          size: context.s(16),
                          color: AppColors.muted,
                        ),
                ),
                child: selected == null
                    ? const SizedBox.shrink()
                    : Text(
                        selected.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openPicker(
    BuildContext context,
    List<CatalogueProduct> products,
  ) async {
    final picked = await showModalBottomSheet<CatalogueProduct>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.s(20)),
        ),
      ),
      builder: (sheetContext) => _ProductSearchSheet(products: products),
    );
    if (picked != null && mounted) {
      widget.onChanged(picked);
    }
  }
}

class _ProductSearchSheet extends StatefulWidget {
  const _ProductSearchSheet({required this.products});

  final List<CatalogueProduct> products;

  @override
  State<_ProductSearchSheet> createState() => _ProductSearchSheetState();
}

class _ProductSearchSheetState extends State<_ProductSearchSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? widget.products
        : widget.products
              .where(
                (p) => p.name.toLowerCase().contains(_query.trim().toLowerCase()),
              )
              .toList(growable: false);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.s(20),
            context.s(16),
            context.s(20),
            MediaQuery.viewInsetsOf(context).bottom + context.s(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const FigText('Select product', style: AppText.title),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(CupertinoIcons.xmark),
                  ),
                ],
              ),
              SizedBox(height: context.s(8)),
              RakTextField(
                controller: _search,
                hintText: 'Search products…',
                prefixIcon: Icon(
                  CupertinoIcons.search,
                  size: context.s(16),
                  color: AppColors.muted,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              SizedBox(height: context.s(AppSpacing.sm)),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: FigText(
                          'No matching products found.',
                          style: AppText.body,
                          color: AppColors.muted,
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.line),
                        itemBuilder: (context, index) {
                          final product = filtered[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: FigText(product.name, style: AppText.label),
                            subtitle: product.specs.trim().isEmpty
                                ? null
                                : FigText(
                                    product.specs,
                                    style: AppText.caption,
                                    color: AppColors.muted,
                                  ),
                            onTap: () => Navigator.of(context).pop(product),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
