import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rak_customer/core/domain/failures/failure.dart';
import 'package:rak_customer/core/network/api_client.dart';
import 'package:rak_customer/core/network/api_error_parser.dart';
import 'package:rak_customer/core/storage/in_memory_session_storage.dart';
import 'package:rak_customer/core/storage/session_storage.dart';

void main() {
  group('ApiErrorParser', () {
    test('parses standard error envelope for validation, not_found, unauthorized', () {
      final validation = ApiErrorParser.fromResponse(
        400,
        jsonEncode({
          'error': {'code': 'validation', 'message': 'Code must be 6 digits.'},
        }),
      );
      expect(validation, isA<ValidationFailure>());
      expect(validation.message, 'Code must be 6 digits.');

      final notFound = ApiErrorParser.fromResponse(
        404,
        jsonEncode({
          'error': {'code': 'not_found', 'message': 'Product not found.'},
        }),
      );
      expect(notFound, isA<NotFoundFailure>());
      expect(notFound.message, 'Product not found.');

      final unauthorized = ApiErrorParser.fromResponse(
        401,
        jsonEncode({
          'status': 'error',
          'code': 401,
          'message': 'Unauthorized: Session expired or invalid token.',
        }),
      );
      expect(unauthorized, isA<UnauthorizedFailure>());
      expect(
        unauthorized.message,
        'Unauthorized: Session expired or invalid token.',
      );
    });
  });

  group('ApiClient', () {
    late HttpServer server;
    late InMemorySessionStorage storage;
    late ApiClient client;

    setUp(() async {
      HttpOverrides.global = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      storage = InMemorySessionStorage();
      client = ApiClient(
        sessionStorage: storage,
        baseUrl: 'http://${server.address.host}:${server.port}/customer_app_handler.php',
      );
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('dispatches ?key=, Bearer token, and refreshes on 401 once', () async {
      await storage.saveSession(
        const StoredSession(
          accountId: '12',
          accessToken: 'expired_token',
          refreshToken: 'expired_token',
        ),
      );

      var projectsCalls = 0;
      server.listen((req) async {
        final key = req.uri.queryParameters['key'];
        final auth = req.headers.value(HttpHeaders.authorizationHeader);
        if (key == 'projects') {
          projectsCalls++;
          if (auth == 'Bearer expired_token') {
            req.response.statusCode = 401;
            req.response.write(jsonEncode({
              'error': {'code': 'unauthorized', 'message': 'Expired'},
            }));
          } else {
            req.response.statusCode = 200;
            req.response.write(jsonEncode({'items': [], 'nextCursor': null}));
          }
        } else if (key == 'refresh-token') {
          req.response.statusCode = 200;
          req.response.write(jsonEncode({
            'status': 'success',
            'token': 'fresh_token',
          }));
        }
        await req.response.close();
      });

      final result = await client.get('projects');
      expect(projectsCalls, 2);
      expect(result, isA<Map<String, dynamic>>());
      final updated = await storage.readSession();
      expect(updated?.accessToken, 'fresh_token');
    });

    test('returns null on 204 No Content', () async {
      await storage.saveSession(
        const StoredSession(
          accountId: '12',
          accessToken: 'valid_token',
          refreshToken: 'valid_token',
        ),
      );

      server.listen((req) async {
        req.response.statusCode = 204;
        await req.response.close();
      });

      final result = await client.get('get-delivery-address');
      expect(result, isNull);
    });
  });
}
