import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/domain/entities/shop_branch.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_selected_shop_branch.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/select_shop_branch.dart';

class ShopBranchCubit extends Cubit<ShopBranch> {
  ShopBranchCubit({
    required GetSelectedShopBranch getSelectedShopBranch,
    required SelectShopBranch selectShopBranch,
  }) : _getSelectedShopBranch = getSelectedShopBranch,
       _selectShopBranch = selectShopBranch,
       super(ShopBranch.kochi);

  final GetSelectedShopBranch _getSelectedShopBranch;
  final SelectShopBranch _selectShopBranch;
  bool _isLoading = false;
  bool _hasLoaded = false;

  Future<void> load({bool forceRefresh = false}) async {
    if (_isLoading || (_hasLoaded && !forceRefresh)) return;
    _isLoading = true;
    try {
      final result = await _getSelectedShopBranch();
      if (isClosed) return;
      result.fold(
        onSuccess: (branch) {
          _hasLoaded = true;
          emit(branch);
        },
        onFailure: (_) {},
      );
    } finally {
      _isLoading = false;
    }
  }

  Future<void> select(String id) async {
    final result = await _selectShopBranch(id);
    if (isClosed) return;
    result.fold(onSuccess: emit, onFailure: (_) {});
  }
}
