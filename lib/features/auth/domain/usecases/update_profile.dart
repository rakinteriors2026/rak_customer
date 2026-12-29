import 'package:rak_customer/core/domain/entities/account.dart';
import 'package:rak_customer/core/domain/repositories/auth_repository.dart';
import 'package:rak_customer/core/domain/result.dart';

class UpdateProfile {
  const UpdateProfile(this._repository);

  final AuthRepository _repository;

  Future<Result<Account>> call({
    String? displayName,
    String? email,
  }) {
    return _repository.updateProfile(
      displayName: displayName,
      email: email,
    );
  }
}
