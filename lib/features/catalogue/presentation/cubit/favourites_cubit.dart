import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/core/domain/session_teardown.dart';

class FavouritesCubit extends Cubit<Set<String>> implements SessionScoped {
  FavouritesCubit() : super(const {});

  void toggle(String productId) {
    final next = {...state};
    if (!next.add(productId)) {
      next.remove(productId);
    }
    emit(next);
  }

  // F-07: favourites are per-account; drop them on sign-out / account switch.
  @override
  void clearSession() {
    if (!isClosed) emit(const {});
  }
}
