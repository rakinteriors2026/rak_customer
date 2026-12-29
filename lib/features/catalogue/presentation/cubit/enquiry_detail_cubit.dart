import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rak_customer/features/catalogue/domain/entities/product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/get_product_enquiry.dart';
import 'package:rak_customer/features/catalogue/domain/usecases/update_enquiry_status.dart';

sealed class EnquiryDetailState {
  const EnquiryDetailState();
}

class EnquiryDetailLoading extends EnquiryDetailState {
  const EnquiryDetailLoading();
}

class EnquiryDetailLoaded extends EnquiryDetailState {
  const EnquiryDetailLoaded(
    this.enquiry, {
    this.busy = false,
    this.notice,
    this.isErrorNotice = false,
  });
  final ProductEnquiry enquiry;
  final bool busy;
  final String? notice;
  final bool isErrorNotice;
}

class EnquiryDetailError extends EnquiryDetailState {
  const EnquiryDetailError(this.message);
  final String message;
}

class EnquiryDetailCubit extends Cubit<EnquiryDetailState> {
  EnquiryDetailCubit({
    required GetProductEnquiry getProductEnquiry,
    required UpdateEnquiryStatus updateEnquiryStatus,
    required this.enquiryId,
  }) : _getProductEnquiry = getProductEnquiry,
       _updateEnquiryStatus = updateEnquiryStatus,
       super(const EnquiryDetailLoading());

  final GetProductEnquiry _getProductEnquiry;
  final UpdateEnquiryStatus _updateEnquiryStatus;
  final String enquiryId;
  bool _isLoading = false;

  Future<void> load({bool forceRefresh = false}) async {
    if (_isLoading && !forceRefresh) return;
    _isLoading = true;
    try {
      emit(const EnquiryDetailLoading());
      final result = await _getProductEnquiry(
        enquiryId,
        forceRefresh: forceRefresh,
      );
      if (isClosed) return;
      result.fold(
        onSuccess: (enquiry) => emit(EnquiryDetailLoaded(enquiry)),
        onFailure: (failure) => emit(EnquiryDetailError(failure.message)),
      );
    } finally {
      _isLoading = false;
    }
  }

  Future<void> accept({String? notes}) =>
      _respond(status: 'accepted', note: notes, successMsg: 'Quote accepted.');

  Future<void> decline({String? reason}) =>
      _respond(status: 'declined', note: reason, successMsg: 'Quote declined.');

  Future<void> _respond({
    required String status,
    String? note,
    required String successMsg,
  }) async {
    final current = state;
    if (current is! EnquiryDetailLoaded || current.busy) return;
    emit(EnquiryDetailLoaded(current.enquiry, busy: true));
    final result = await _updateEnquiryStatus(
      enquiryId: enquiryId,
      status: status,
      note: note,
    );
    if (isClosed) return;
    result.fold(
      onSuccess: (enquiry) =>
          emit(EnquiryDetailLoaded(enquiry, notice: successMsg)),
      onFailure: (failure) => emit(
        EnquiryDetailLoaded(
          current.enquiry,
          notice: failure.message,
          isErrorNotice: true,
        ),
      ),
    );
  }
}
