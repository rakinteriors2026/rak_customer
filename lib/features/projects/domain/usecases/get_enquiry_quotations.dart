import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/projects/domain/entities/enquiry_quotation.dart';
import 'package:rak_customer/features/projects/domain/repositories/project_repository.dart';

class GetEnquiryQuotations {
  const GetEnquiryQuotations(this._repository);

  final ProjectRepository _repository;

  Future<Result<List<EnquiryQuotation>>> call({
    required String enqNo,
    String? qid,
    bool? isForwardedToProduction,
  }) {
    return _repository.getEnquiryQuotations(
      enqNo: enqNo,
      qid: qid,
      isForwardedToProduction: isForwardedToProduction,
    );
  }
}
