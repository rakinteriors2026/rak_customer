import 'package:rak_customer/core/config/local_demo_config.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/domain/entities/account.dart';
import 'package:rak_customer/core/domain/entities/otp_challenge.dart';
import 'package:rak_customer/core/domain/entities/session.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/domain/repositories/auth_repository.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/json_parsers.dart';
import 'package:rak_customer/core/storage/session_storage.dart';

class AuthRemoteRepositoryImpl implements AuthRepository {
  AuthRemoteRepositoryImpl({
    required ApiClient api,
    required SessionStorage sessionStorage,
    required Clock clock,
  }) : _api = api,
       _sessionStorage = sessionStorage,
       _clock = clock;

  final ApiClient _api;
  final SessionStorage _sessionStorage;
  final Clock _clock;

  String _backendPhone(String phone) {
    final trimmed = phone.replaceAll(RegExp(r'\s+'), '');
    if (trimmed.startsWith('+91') && trimmed.length == 13) {
      return trimmed.substring(3);
    }
    if (trimmed.startsWith('91') && trimmed.length == 12) {
      return trimmed.substring(2);
    }
    return trimmed;
  }

  @override
  Future<Result<OtpChallenge>> requestOtp({
    required String phone,
    required String purpose,
  }) async {
    try {
      final raw = await _api.post(
        'get-login-otp',
        auth: ApiAuthMode.none,
        body: {'otp_for': _backendPhone(phone)},
      );
      final data = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
      final status = JsonParsers.str(data['status']).toLowerCase();
      final otpStatus = JsonParsers.nullableInt(data['otp_status']);
      final hasChallengePayload =
          data.containsKey('expiresAt') ||
          data.containsKey('resendAfter') ||
          (data['id'] != null && data['phone'] != null);
      final isExplicitFailure =
          (status.isNotEmpty && status != 'success') ||
          (otpStatus != null && otpStatus != 1) ||
          (!hasChallengePayload && status != 'success');
      if (isExplicitFailure) {
        final msg = JsonParsers.nullableStr(data['message']) ??
            'Failed to send OTP. Please try again.';
        return Err(ValidationFailure(msg));
      }
      final now = _clock.now();
      final resolvedPhone = JsonParsers.nullableStr(data['phone']) ?? phone;
      final expiresAt = data['expiresAt'] != null
          ? JsonParsers.dateTime(data['expiresAt']).toLocal()
          : now.add(LocalDemoConfig.otpTtl);
      final resendAfter = data['resendAfter'] != null
          ? JsonParsers.dateTime(data['resendAfter']).toLocal()
          : now.add(LocalDemoConfig.resendCooldown);
      return Success(
        OtpChallenge(
          id: resolvedPhone,
          phone: resolvedPhone,
          expiresAt: expiresAt,
          resendAfter: resendAfter,
        ),
      );
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<Session>> verifyOtp({
    required String challengeId,
    required String code,
  }) async {
    try {
      final raw = await _api.post(
        'customer-login',
        auth: ApiAuthMode.none,
        body: {
          'username': _backendPhone(challengeId),
          'password': code,
          'device_name': 'Flutter App',
        },
      );
      final data = raw as Map<String, dynamic>;
      final status = JsonParsers.str(data['status']).toLowerCase();
      if (status.isNotEmpty && status != 'success') {
        final msg = JsonParsers.nullableStr(data['message']) ??
            'Invalid verification code.';
        return Err(UnauthorizedFailure(msg));
      }
      final sessionMap = data['session'] as Map<String, dynamic>?;
      final accessToken = JsonParsers.nullableStr(data['accessToken']) ??
          JsonParsers.nullableStr(data['token']) ??
          JsonParsers.nullableStr(sessionMap?['accessToken']) ??
          JsonParsers.nullableStr(sessionMap?['token']) ??
          '';
      if (accessToken.isEmpty) {
        final msg = JsonParsers.nullableStr(data['message']) ??
            'Invalid login response.';
        return Err(UnauthorizedFailure(msg));
      }
      final refreshToken = JsonParsers.nullableStr(data['refreshToken']) ??
          JsonParsers.nullableStr(sessionMap?['refreshToken']) ??
          accessToken;
      final account = _parseAccount(data, fallbackPhone: challengeId);
      final session = Session(
        account: account,
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      await _sessionStorage.saveSession(
        StoredSession(
          accountId: account.id,
          accessToken: accessToken,
          refreshToken: refreshToken,
        ),
      );
      return Success(session);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<Session?>> currentSession() async {
    try {
      final stored = await _sessionStorage.readSession();
      if (stored == null || stored.accessToken.isEmpty) {
        return const Success(null);
      }
      final raw = await _api.get('customer-profile', auth: ApiAuthMode.required);
      final data = raw as Map<String, dynamic>;
      if (data.containsKey('valid') && !JsonParsers.boolVal(data['valid'])) {
        await _sessionStorage.clearSession();
        return const Success(null);
      }
      final account = _parseAccount(data);
      final latestStored = await _sessionStorage.readSession() ?? stored;
      return Success(
        Session(
          account: account,
          accessToken: latestStored.accessToken,
          refreshToken: latestStored.refreshToken,
        ),
      );
    } on UnauthorizedFailure {
      await _sessionStorage.clearSession();
      return const Success(null);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await _api.post('customer-logout', auth: ApiAuthMode.optional);
    } catch (_) {
      // Always clear local session even if network logout fails.
    }
    await _sessionStorage.clearSession();
    return const Success(null);
  }

  @override
  Future<Result<Account>> updateProfile({
    String? displayName,
    String? email,
  }) async {
    try {
      final body = <String, dynamic>{
        if (displayName != null) 'displayName': displayName.trim(),
        if (email != null) 'email': email.trim(),
      };
      final raw = await _api.post(
        'update-profile',
        auth: ApiAuthMode.required,
        body: body,
      );
      final account = _parseAccount(raw as Map<String, dynamic>);
      return Success(account);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> deleteAccount({
    required String challengeId,
    required String code,
    required String phone,
  }) async {
    try {
      // disable-customer-login takes only the phone number, so the server
      // does not check the code. Verify it first with the same call sign-in
      // uses; a wrong or expired code stops here.
      final verified = await verifyOtp(challengeId: phone, code: code);
      if (verified case Err(:final failure)) return Err(failure);
      await _api.post(
        'disable-customer-login',
        auth: ApiAuthMode.required,
        body: {'phone': _backendPhone(phone)},
      );
      await _sessionStorage.clearSession();
      return const Success(null);
    } on Failure catch (failure) {
      return Err(failure);
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  Account _parseAccount(Map<String, dynamic> data, {String fallbackPhone = ''}) {
    final accountMap = data['account'] as Map<String, dynamic>?;
    final user = data['user'] as Map<String, dynamic>?;
    final details = data['customer_details'] as Map<String, dynamic>?;
    final id = JsonParsers.nullableStr(accountMap?['id']) ??
        JsonParsers.nullableStr(data['id']) ??
        JsonParsers.nullableStr(user?['id']) ??
        '';
    final displayName = JsonParsers.nullableStr(accountMap?['displayName']) ??
        JsonParsers.nullableStr(data['displayName']) ??
        JsonParsers.nullableStr(data['name']) ??
        _joinName(user?['first_name'], user?['last_name']) ??
        JsonParsers.nullableStr(data['user_name']) ??
        'Customer';
    final userName = JsonParsers.nullableStr(accountMap?['userName']) ??
        JsonParsers.nullableStr(data['user_name']) ??
        JsonParsers.nullableStr(user?['user_name']);
    final phone = JsonParsers.nullableStr(accountMap?['phone']) ??
        JsonParsers.nullableStr(details?['mobile1']) ??
        JsonParsers.nullableStr(user?['phone']) ??
        JsonParsers.nullableStr(data['phone']) ??
        userName ??
        fallbackPhone;
    final admissionId = JsonParsers.nullableStr(accountMap?['admissionId']) ??
        JsonParsers.nullableStr(data['admissionId']) ??
        JsonParsers.nullableStr(data['admission_id']) ??
        JsonParsers.nullableStr(details?['admission_id']);
    final enquiryRefNo = JsonParsers.nullableStr(accountMap?['enquiryRefNo']) ??
        JsonParsers.nullableStr(data['enquiryRefNo']) ??
        JsonParsers.nullableStr(data['enquiry_ref_no']) ??
        JsonParsers.nullableStr(details?['enquiry_ref_no']);
    final projectStatus = JsonParsers.nullableStr(accountMap?['projectStatus']) ??
        JsonParsers.nullableStr(data['projectStatus']) ??
        JsonParsers.nullableStr(details?['project_status']);
    final email = JsonParsers.nullableStr(accountMap?['email']) ??
        JsonParsers.nullableStr(data['email']) ??
        JsonParsers.nullableStr(user?['email']);
    final explicitHasProjects =
        accountMap?['hasProjects'] ?? data['hasProjects'];
    final hasProjects = explicitHasProjects != null
        ? JsonParsers.boolVal(explicitHasProjects)
        : (admissionId != null || projectStatus != null);
    return Account(
      id: id,
      phone: phone,
      displayName: displayName,
      hasProjects: hasProjects,
      userName: userName,
      email: email,
      admissionId: admissionId,
      enquiryRefNo: enquiryRefNo,
      projectStatus: projectStatus,
    );
  }

  String? _joinName(dynamic first, dynamic last) {
    final f = JsonParsers.nullableStr(first);
    final l = JsonParsers.nullableStr(last);
    final joined = [?f, ?l].join(' ').trim();
    return joined.isEmpty ? null : joined;
  }
}
