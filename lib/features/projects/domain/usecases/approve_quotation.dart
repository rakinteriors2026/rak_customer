import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/projects/domain/repositories/project_repository.dart';

class ApproveQuotation {
  const ApproveQuotation(this._repository);

  final ProjectRepository _repository;

  Future<Result<void>> call({
    required String refNo,
    required String qId,
  }) {
    return _repository.approveQuotation(refNo: refNo, qId: qId);
  }
}
