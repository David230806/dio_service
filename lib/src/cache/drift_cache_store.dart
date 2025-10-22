import 'dart:convert';
import 'dart:io';

import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'drift_cache_store.g.dart';

@DataClassName('CacheEntry')
class CacheEntries extends Table {
  TextColumn get key => text()();
  TextColumn get json => text()(); // JSON serialized CacheResponse
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [CacheEntries])
class DriftCacheDatabase extends _$DriftCacheDatabase {
  DriftCacheDatabase(QueryExecutor e) : super(e);
  @override
  int get schemaVersion => 1;
}

class DriftCacheStore extends CacheStore {
  final DriftCacheDatabase _db;

  DriftCacheStore._(this._db);

  static Future<DriftCacheStore> open() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'dio_cache.sqlite'));
    final db = DriftCacheDatabase(NativeDatabase(file));
    return DriftCacheStore._(db);
  }

  CacheResponse _cacheResponseFromJson(Map<String, dynamic> json) {
    return CacheResponse(
      cacheControl: CacheControl.fromHeader(
        json['cacheControl'] != null ? [json['cacheControl']] : null,
      ),
      content: json['content'] != null ? base64Decode(json['content']) : null,
      date: json['date'] != null ? DateTime.parse(json['date']) : null,
      eTag: json['eTag'],
      expires: json['expires'] != null ? DateTime.parse(json['expires']) : null,
      headers: json['headers'] != null ? base64Decode(json['headers']) : null,
      key: json['key'],
      lastModified: json['lastModified'],
      maxStale:
          json['maxStale'] != null ? DateTime.parse(json['maxStale']) : null,
      priority: CachePriority.values.firstWhere(
        (e) => e.name == (json['priority'] ?? 'normal'),
        orElse: () => CachePriority.normal,
      ),
      requestDate: DateTime.parse(json['requestDate']),
      responseDate: DateTime.parse(json['responseDate']),
      url: json['url'],
    );
  }

  @override
  Future<void> clean({
    CachePriority priorityOrBelow = CachePriority.high,
    bool staleOnly = false,
  }) async {
    await _db.delete(_db.cacheEntries).go();
  }

  Future<void> close() async => _db.close();

  Future<void> delete(String key, {bool staleOnly = false}) async {
    await (_db.delete(_db.cacheEntries)..where((t) => t.key.equals(key))).go();
  }

  Future<CacheResponse?> get(String key, {String? subKey}) async {
    final entry = await (_db.select(_db.cacheEntries)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    if (entry == null) return null;

    try {
      final Map<String, dynamic> json = jsonDecode(entry.json);
      return _cacheResponseFromJson(json);
    } catch (_) {
      await delete(key);
      return null;
    }
  }

  @override
  Future<void> set(CacheResponse response) async {
    final jsonString = jsonEncode(response.toJson());
    final entry =
        CacheEntriesCompanion.insert(key: response.key, json: jsonString);
    await _db.into(_db.cacheEntries).insertOnConflictUpdate(entry);
  }

  @override
  Future<void> deleteFromPath(RegExp pathPattern,
      {Map<String, String?>? queryParams}) {
    // TODO: implement deleteFromPath
    throw UnimplementedError();
  }

  @override
  Future<bool> exists(String key) {
    // TODO: implement exists
    throw UnimplementedError();
  }

  @override
  Future<List<CacheResponse>> getFromPath(RegExp pathPattern,
      {Map<String, String?>? queryParams}) {
    // TODO: implement getFromPath
    throw UnimplementedError();
  }
}

extension on CacheResponse {
  /// Serialize CacheResponse to JSON.
  Map<String, dynamic> toJson() {
    return {
      'cacheControl': cacheControl.toHeader(),
      'content': content != null ? base64Encode(content!) : null,
      'date': date?.toIso8601String(),
      'eTag': eTag,
      'expires': expires?.toIso8601String(),
      'headers': headers != null ? base64Encode(headers!) : null,
      'key': key,
      'lastModified': lastModified,
      'maxStale': maxStale?.toIso8601String(),
      'priority': priority.name,
      'requestDate': requestDate.toIso8601String(),
      'responseDate': responseDate.toIso8601String(),
      'url': url,
    };
  }
}
