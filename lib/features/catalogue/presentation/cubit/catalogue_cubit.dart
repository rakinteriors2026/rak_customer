import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/domain/entities/page_result.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/catalogue/domain/entities/catalogue_product.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_categories.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_products.dart';

enum CatalogueSort { featured, priceLowToHigh, priceHighToLow, nameAZ }

sealed class CatalogueState {
  const CatalogueState();
}

class CatalogueLoading extends CatalogueState {
  const CatalogueLoading();
}

class CatalogueEmpty extends CatalogueState {
  const CatalogueEmpty();
}

class CatalogueLoaded extends CatalogueState {
  const CatalogueLoaded({
    required this.categories,
    required this.allProducts,
    this.selectedCategoryId,
    this.sort = CatalogueSort.featured,
    this.onlyInStock = false,
    this.salesModeFilter,
  });

  final List<CatalogueCategory> categories;
  final List<CatalogueProduct> allProducts;
  final String? selectedCategoryId;
  final CatalogueSort sort;
  final bool onlyInStock;
  final SalesMode? salesModeFilter;

  List<CatalogueProduct> get products {
    final categoryId = selectedCategoryId;
    var list = allProducts.where((product) {
      if (categoryId != null && product.categoryId != categoryId) {
        return false;
      }
      if (onlyInStock &&
          product.availableQuantity != null &&
          product.availableQuantity! < 1) {
        return false;
      }
      if (salesModeFilter != null && product.salesMode != salesModeFilter) {
        return false;
      }
      return true;
    }).toList();

    switch (sort) {
      case CatalogueSort.featured:
        break;
      case CatalogueSort.priceLowToHigh:
        list.sort((a, b) => _comparePrice(a, b, ascending: true));
      case CatalogueSort.priceHighToLow:
        list.sort((a, b) => _comparePrice(a, b, ascending: false));
      case CatalogueSort.nameAZ:
        list.sort((a, b) {
          final aName = a.name.trim().toLowerCase();
          final bName = b.name.trim().toLowerCase();
          if (aName.isEmpty && bName.isEmpty) return 0;
          if (aName.isEmpty) return 1;
          if (bName.isEmpty) return -1;
          return aName.compareTo(bName);
        });
    }
    return List<CatalogueProduct>.unmodifiable(list);
  }

  static int _comparePrice(
    CatalogueProduct a,
    CatalogueProduct b, {
    required bool ascending,
  }) {
    final aPrice = _sortablePrice(a);
    final bPrice = _sortablePrice(b);
    if (aPrice == null && bPrice == null) return 0;
    if (aPrice == null) return 1;
    if (bPrice == null) return -1;
    return ascending ? aPrice.compareTo(bPrice) : bPrice.compareTo(aPrice);
  }

  static int? _sortablePrice(CatalogueProduct product) {
    if (product.salesMode == SalesMode.quotationOnly) return null;
    final price = product.priceMinor;
    if (price == null || price <= 0) return null;
    return price;
  }

  CatalogueLoaded copyWith({
    List<CatalogueCategory>? categories,
    List<CatalogueProduct>? allProducts,
    String? selectedCategoryId,
    bool clearCategory = false,
    CatalogueSort? sort,
    bool? onlyInStock,
    SalesMode? salesModeFilter,
    bool clearSalesMode = false,
  }) {
    return CatalogueLoaded(
      categories: categories ?? this.categories,
      allProducts: allProducts ?? this.allProducts,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      sort: sort ?? this.sort,
      onlyInStock: onlyInStock ?? this.onlyInStock,
      salesModeFilter: clearSalesMode
          ? null
          : (salesModeFilter ?? this.salesModeFilter),
    );
  }
}

class CatalogueError extends CatalogueState {
  const CatalogueError(this.message);
  final String message;
}

class CatalogueCubit extends Cubit<CatalogueState> {
  CatalogueCubit({
    required GetCategories getCategories,
    required GetProducts getProducts,
  }) : _getCategories = getCategories,
       _getProducts = getProducts,
       super(const CatalogueLoading());

  final GetCategories _getCategories;
  final GetProducts _getProducts;
  bool _isLoading = false;
  bool _productsLoaded = false;
  bool _categoriesLoaded = false;

  Future<void> load({
    String? categoryId,
    bool forceRefresh = false,
    bool includeCategories = true,
  }) async {
    if (_isLoading) return;
    final needProducts = forceRefresh || !_productsLoaded;
    final needCategories =
        includeCategories && (forceRefresh || !_categoriesLoaded);
    if (!needProducts && !needCategories) {
      if (categoryId != null && state is CatalogueLoaded) {
        selectCategory(categoryId);
      }
      return;
    }
    _isLoading = true;
    if (needProducts) _productsLoaded = true;
    if (needCategories) _categoriesLoaded = true;
    try {
      final existing = state is CatalogueLoaded
          ? state as CatalogueLoaded
          : null;
      if (existing == null) {
        emit(const CatalogueLoading());
      }

      final categoriesResult = needCategories
          ? await _getCategories()
          : Success<List<CatalogueCategory>>(existing?.categories ?? const []);
      final productsResult = needProducts
          ? await _getProducts()
          : Success<PageResult<CatalogueProduct>>(
              PageResult(items: existing?.allProducts ?? const []),
            );
      if (isClosed) return;

      if (productsResult.isFailure) {
        emit(CatalogueError(productsResult.failureOrNull!.message));
        return;
      }

      _productsLoaded = true;
      if (needCategories && categoriesResult.isSuccess) {
        _categoriesLoaded = true;
      }
      final products = productsResult.valueOrNull!.items;
      if (products.isEmpty) {
        emit(const CatalogueEmpty());
        return;
      }
      emit(
        CatalogueLoaded(
          categories:
              categoriesResult.valueOrNull ?? existing?.categories ?? const [],
          allProducts: products,
          selectedCategoryId: categoryId ?? existing?.selectedCategoryId,
        ),
      );
    } finally {
      _isLoading = false;
    }
  }

  void selectCategory(String? categoryId) {
    if (isClosed) return;
    final current = state;
    if (current is! CatalogueLoaded) {
      load(categoryId: categoryId);
      return;
    }
    if (current.selectedCategoryId == categoryId) return;
    emit(
      current.copyWith(
        selectedCategoryId: categoryId,
        clearCategory: categoryId == null,
      ),
    );
  }

  void applyFilters({
    CatalogueSort? sort,
    bool? onlyInStock,
    SalesMode? salesModeFilter,
    bool clearSalesMode = false,
  }) {
    if (isClosed) return;
    final current = state;
    if (current is! CatalogueLoaded) return;
    emit(
      current.copyWith(
        sort: sort,
        onlyInStock: onlyInStock,
        salesModeFilter: salesModeFilter,
        clearSalesMode: clearSalesMode,
      ),
    );
  }

  void resetFilters() {
    if (isClosed) return;
    final current = state;
    if (current is! CatalogueLoaded) return;
    emit(
      current.copyWith(
        sort: CatalogueSort.featured,
        onlyInStock: false,
        clearSalesMode: true,
      ),
    );
  }
}
