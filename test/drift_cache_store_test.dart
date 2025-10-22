import 'dart:convert';
import 'dart:io';

import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:dio_service/src/cache/drift_cache_store.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'test_utils.dart';

void main() {
  group('DriftCacheStore', () {
    late Directory tempDir;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('drift_cache_test');
      PathProviderPlatform.instance = FakePathProviderPlatform(tempDir.path);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('set and get roundtrip', () async {
      final store = await DriftCacheStore.open();
      final response = CacheResponse(
        cacheControl: CacheControl(maxStale: 7 * 24 * 60 * 60),
        content: utf8.encode('hello'),
        date: DateTime.now().toUtc(),
        eTag: 'etag',
        expires: DateTime.now().toUtc().add(const Duration(days: 1)),
        headers: utf8.encode('headers'),
        key: 'key1',
        lastModified: 'yesterday',
        maxStale: DateTime.now().toUtc().add(const Duration(days: 7)),
        priority: CachePriority.high,
        requestDate: DateTime.now().toUtc(),
        responseDate: DateTime.now().toUtc(),
        url: 'https://example.com',
      );

      await store.set(response);
      final got = await store.get('key1');

      expect(got, isNotNull);
      expect(got!.key, response.key);
      expect(got.url, response.url);
      expect(got.content, response.content);
      expect(got.priority, response.priority);
      await store.close();
    });

    test('clean removes all entries', () async {
      final store = await DriftCacheStore.open();
      await store.set(CacheResponse(
        cacheControl: CacheControl(),
        content: null,
        date: null,
        eTag: null,
        expires: null,
        headers: null,
        key: 'a',
        lastModified: null,
        maxStale: null,
        priority: CachePriority.normal,
        requestDate: DateTime.now().toUtc(),
        responseDate: DateTime.now().toUtc(),
        url: 'u',
      ));
      await store.set(CacheResponse(
        cacheControl: CacheControl(),
        content: null,
        date: null,
        eTag: null,
        expires: null,
        headers: null,
        key: 'b',
        lastModified: null,
        maxStale: null,
        priority: CachePriority.normal,
        requestDate: DateTime.now().toUtc(),
        responseDate: DateTime.now().toUtc(),
        url: 'u',
      ));

      await store.clean();

      expect(await store.get('a'), isNull);
      expect(await store.get('b'), isNull);
      await store.close();
    });

    test('delete removes matching key', () async {
      final store = await DriftCacheStore.open();
      await store.set(CacheResponse(
        cacheControl: CacheControl(),
        content: null,
        date: null,
        eTag: null,
        expires: null,
        headers: null,
        key: 'to-delete',
        lastModified: null,
        maxStale: null,
        priority: CachePriority.normal,
        requestDate: DateTime.now().toUtc(),
        responseDate: DateTime.now().toUtc(),
        url: 'u',
      ));
      await store.delete('to-delete');
      expect(await store.get('to-delete'), isNull);
      await store.close();
    });
  });
}
