import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/features/notifications/domain/entities/in_app_notification.dart';
import 'package:rak_customer/features/notifications/domain/repositories/notification_repository.dart';

class NotificationRemoteRepositoryImpl implements NotificationRepository {
  NotificationRemoteRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Result<List<InAppNotification>>> getNotifications(
    String accountId,
  ) async {
    try {
      final raw = await _api.get(
        'notifications',
        auth: ApiAuthMode.required,
      );
      final data = raw as Map<String, dynamic>;
      final items = JsonParsers.mapList(data['items'])
          .map(_parseNotification)
          .toList(growable: false);
      return Success(items);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<InAppNotification>> markRead({
    required String accountId,
    required String notificationId,
  }) async {
    try {
      final raw = await _api.post(
        'notification-read',
        auth: ApiAuthMode.required,
        body: {'id': notificationId},
      );
      return Success(_parseNotification(raw as Map<String, dynamic>));
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<NotificationDestination>> recheckAccess({
    required String accountId,
    required InAppNotification notification,
  }) async {
    try {
      final raw = await _api.post(
        'notification-recheck',
        auth: ApiAuthMode.required,
        body: {'id': notification.id},
      );
      final data = raw as Map<String, dynamic>;
      final destination = JsonParsers.str(data['destination'], 'none');
      if (destination == 'project') {
        final projectId = JsonParsers.nullableStr(data['projectId']);
        if (projectId != null) {
          return Success(NotificationDestinationProject(projectId));
        }
      }
      if (destination == 'denied') {
        return const Success(NotificationDestinationDenied());
      }
      return const Success(NotificationDestinationNone());
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<DeviceRegistration>> registerDevice({
    required String accountId,
    required DeviceIdentity identity,
  }) async {
    try {
      final raw = await _api.post(
        'register-device',
        auth: ApiAuthMode.required,
        body: {
          'platform': identity.platform,
          'installationId': identity.installationId,
          'pushToken': identity.pushToken,
          'pushPermissionGranted': identity.pushPermissionGranted,
        },
      );
      final data = raw as Map<String, dynamic>;
      return Success(
        DeviceRegistration(
          id: JsonParsers.str(data['id']),
          accountId: JsonParsers.str(data['accountId'], accountId),
          platform: JsonParsers.str(data['platform'], identity.platform),
          installationId: JsonParsers.str(
            data['installationId'],
            identity.installationId,
          ),
          pushToken: JsonParsers.nullableStr(data['pushToken']),
        ),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> unregisterDevice({
    required String accountId,
    required String installationId,
  }) async {
    try {
      await _api.delete(
        'unregister-device',
        auth: ApiAuthMode.required,
        query: {'installationId': installationId},
      );
      return const Success(null);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  InAppNotification _parseNotification(Map<String, dynamic> json) {
    return InAppNotification(
      id: JsonParsers.str(json['id']),
      title: JsonParsers.str(json['title']),
      body: JsonParsers.str(json['body']),
      targetType: JsonParsers.str(json['targetType'], 'none'),
      targetId: JsonParsers.str(json['targetId']),
      read: JsonParsers.boolVal(json['read']),
      createdAt: JsonParsers.dateTime(json['createdAt']),
    );
  }
}
