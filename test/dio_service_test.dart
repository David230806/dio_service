import 'dart:convert';
import 'dart:io';

import 'package:dio_service/src/dio_service_client.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'test_utils.dart';

void main() {
  group('DioService', () {
    late TestServer server;
    late Directory tempDir;

    setUpAll(() {
      // Avoid noisy warnings in tests where multiple databases are created
      // across different test cases.
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('dio_service_test');
      PathProviderPlatform.instance = FakePathProviderPlatform(tempDir.path);
      server = await TestServer.start();
    });

    tearDown(() async {
      await server.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('adds Authorization header and parses success', () async {
      String? lastAuthHeader;
      server.handler = (req) async {
        lastAuthHeader = req.headers.value(HttpHeaders.authorizationHeader);
        final body = utf8.encode(jsonEncode({'ok': true}));
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.json;
        req.response.add(body);
        await req.response.close();
      };

      final service = await DioServiceClent.create(
        baseUrl: server.baseUri.toString(),
        getToken: () async => 'token123',
      );

      final result = await service.get<Map<String, dynamic>>('/ok');

      expect(result.isSuccess, isTrue);
      expect(result.data, containsPair('ok', true));
      expect(lastAuthHeader, 'Bearer token123');
    });

    test('401 triggers refresh and retries with new token', () async {
      int hits = 0;
      final seenAuthHeaders = <String?>[];
      server.handler = (req) async {
        seenAuthHeaders.add(req.headers.value(HttpHeaders.authorizationHeader));
        hits++;
        if (hits == 1) {
          req.response.statusCode = HttpStatus.unauthorized;
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.json;
        req.response.add(utf8.encode(jsonEncode({'ok': true})));
        await req.response.close();
      };

      final service = await DioServiceClent.create(
        baseUrl: server.baseUri.toString(),
        getToken: () async => 'oldtoken',
        refreshToken: (refreshToken) async {
          expect(refreshToken, 'oldtoken');
          return 'newtoken';
        },
      );

      final result = await service.get<Map<String, dynamic>>('/needs-refresh');

      expect(result.isSuccess, isTrue);
      expect(result.data, containsPair('ok', true));
      expect(hits, 2);
      // First try with oldtoken, retry with newtoken
      expect(seenAuthHeaders.first, 'Bearer oldtoken');
      expect(seenAuthHeaders.last, 'Bearer newtoken');
    });

    test('failure returns ApiResult.failure with status code', () async {
      server.handler = (req) async {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      };

      final service = await DioServiceClent.create(
        baseUrl: server.baseUri.toString(),
      );

      final result = await service.post<Map<String, dynamic>>('/error');

      expect(result.isSuccess, isFalse);
      expect(result.error, isNotNull);
      expect(result.statusCode, HttpStatus.internalServerError);
    });

    test('put returns success', () async {
      server.handler = (req) async {
        final bodyString = await utf8.decoder.bind(req).join();
        final body = bodyString.isNotEmpty ? jsonDecode(bodyString) : null;
        expect(body, containsPair('name', 'test'));
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.json;
        req.response.add(utf8.encode(jsonEncode({'updated': true})));
        await req.response.close();
      };

      final service = await DioServiceClent.create(
        baseUrl: server.baseUri.toString(),
      );

      final result = await service.put<Map<String, dynamic>>(
        '/item/1',
        data: {'name': 'test'},
      );

      expect(result.isSuccess, isTrue);
      expect(result.data, containsPair('updated', true));
    });

    test('patch returns success', () async {
      server.handler = (req) async {
        final bodyString = await utf8.decoder.bind(req).join();
        final body = bodyString.isNotEmpty ? jsonDecode(bodyString) : null;
        expect(body, containsPair('field', 'value'));
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.json;
        req.response.add(utf8.encode(jsonEncode({'patched': true})));
        await req.response.close();
      };

      final service = await DioServiceClent.create(
        baseUrl: server.baseUri.toString(),
      );

      final result = await service.patch<Map<String, dynamic>>(
        '/item/1',
        data: {'field': 'value'},
      );

      expect(result.isSuccess, isTrue);
      expect(result.data, containsPair('patched', true));
    });

    test('delete returns success', () async {
      server.handler = (req) async {
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.contentType = ContentType.json;
        req.response.add(utf8.encode(jsonEncode({'deleted': true})));
        await req.response.close();
      };

      final service = await DioServiceClent.create(
        baseUrl: server.baseUri.toString(),
      );

      final result = await service.delete<Map<String, dynamic>>('/item/1');

      expect(result.isSuccess, isTrue);
      expect(result.data, containsPair('deleted', true));
    });

    test('delete failure returns ApiResult.failure with status code', () async {
      server.handler = (req) async {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      };

      final service = await DioServiceClent.create(
        baseUrl: server.baseUri.toString(),
      );

      final result = await service.delete<Map<String, dynamic>>('/item/1');

      expect(result.isSuccess, isFalse);
      expect(result.error, isNotNull);
      expect(result.statusCode, HttpStatus.internalServerError);
    });
  });
}
