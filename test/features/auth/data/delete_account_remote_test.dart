import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rak_customer/core/domain/clock.dart';
import 'package:rak_customer/core/domain/result.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/storage/in_memory_session_storage.dart';
import 'package:rak_customer/core/storage/session_storage.dart';
import 'package:rak_customer/features/auth/data/repositories/auth_remote_repository_impl.dart';

/// Delete account = verify the OTP with customer-login, then call
/// disable-customer-login (which takes only the phone number).
void main() {
  late HttpServer server;
  late InMemorySessionStorage storage;
  late AuthRemoteRepositoryImpl repo;
  late List<({String key, Map<String, dynamic> body, String? auth})> calls;

  setUp(() async {
    HttpOverrides.global = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    storage = InMemorySessionStorage();
    await storage.saveSession(
      const StoredSession(
        accountId: '7',
        accessToken: 'token-1',
        refreshToken: 'token-1',
      ),
    );
    calls = [];
    repo = AuthRemoteRepositoryImpl(
      api: ApiClient(
        sessionStorage: storage,
        baseUrl:
            'http://${server.address.host}:${server.port}/customer_app_handler.php',
      ),
      sessionStorage: storage,
      clock: const Clock(),
    );
  });

  tearDown(() async {
    await server.close(force: true);
  });

  void serve({required bool codeOk}) {
    server.listen((req) async {
      final key = req.uri.queryParameters['key'] ?? '';
      final text = await utf8.decoder.bind(req).join();
      final body = text.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>;
      calls.add((
        key: key,
        body: body,
        auth: req.headers.value(HttpHeaders.authorizationHeader),
      ));
      req.response.headers.contentType = ContentType.json;
      if (key == 'customer-login') {
        req.response.write(
          jsonEncode(
            codeOk
                ? {
                    'status': 'success',
                    'token': 'token-2',
                    'user': {'id': '7', 'first_name': 'Test'},
                  }
                : {'status': 'error', 'message': 'Invalid OTP.'},
          ),
        );
      } else {
        req.response.write(jsonEncode({'status': 'success'}));
      }
      await req.response.close();
    });
  }

  test('wrong code stops before disabling the login', () async {
    serve(codeOk: false);

    final result = await repo.deleteAccount(
      challengeId: 'c1',
      code: '000000',
      phone: '+91 98765 43210',
    );

    expect(result, isA<Err<void>>());
    expect(calls.map((c) => c.key), ['customer-login']);
    expect(await storage.readSession(), isNotNull);
  });

  test('right code disables the login by phone and clears the session',
      () async {
    serve(codeOk: true);

    final result = await repo.deleteAccount(
      challengeId: 'c1',
      code: '123456',
      phone: '+91 98765 43210',
    );

    expect(result, isA<Success<void>>());
    expect(calls.map((c) => c.key), [
      'customer-login',
      'disable-customer-login',
    ]);
    final disable = calls.last;
    expect(disable.body['key'], 'disable-customer-login');
    expect(disable.body['phone'], '9876543210');
    expect(disable.auth, 'Bearer token-2');
    expect(await storage.readSession(), isNull);
  });
}
