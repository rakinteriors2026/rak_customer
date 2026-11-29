import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/features/notifications/domain/entities/in_app_notification.dart';
import 'package:rak_customer/features/notifications/domain/repositories/notification_repository.dart';

class RegisterDevice {
  const RegisterDevice(
    this._repository,
    this._identity, {
    this.resolveIdentity,
  });

  final NotificationRepository _repository;
  final DeviceIdentity _identity;
  final Future<DeviceIdentity> Function()? resolveIdentity;

  Future<Result<DeviceRegistration>> call(String accountId) async {
    final identity = resolveIdentity != null
        ? await resolveIdentity!()
        : _identity;
    return _repository.registerDevice(
      accountId: accountId,
      identity: identity,
    );
  }
}
