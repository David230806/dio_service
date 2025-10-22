import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:dio_service/dio_service.dart';
import 'package:dio_service/src/cache/drift_cache_store.dart';

/// A reusable, batteries-included networking service built on top of Dio.
///
/// Features:
/// - Configurable auth via [getToken] and [refreshToken]
/// - Automatic token refresh and transparent retry on 401
/// - Drift-backed HTTP cache via `dio_cache_interceptor`
/// - Unified [ApiResult] wrapper for success and error paths
class DioServiceClent implements DioService {
  late final Dio _dio;
  final String baseUrl;
  final TokenProvider? getToken;
  final TokenRefresher? refreshToken;
  final CacheOptions _cacheOptions;

  DioServiceClent._internal(
    this._dio,
    this.baseUrl,
    this.getToken,
    this.refreshToken,
    this._cacheOptions,
  );

  /// Creates a configured [DioService] instance.
  ///
  /// - [baseUrl]: base URL for all relative requests.
  /// - [getToken]: optional token provider to attach `Authorization` headers.
  /// - [refreshToken]: optional refresher invoked on 401 to obtain a new token.
  static Future<DioService> create({
    required String baseUrl,
    TokenProvider? getToken,
    TokenRefresher? refreshToken,
  }) async {
    final driftStore = await DriftCacheStore.open();
    final cacheOptions = CacheOptions(
      store: driftStore,
      policy: CachePolicy.request,
      maxStale: const Duration(days: 7),
    );

    final dio = Dio(BaseOptions(baseUrl: baseUrl));
    final service = DioServiceClent._internal(
        dio, baseUrl, getToken, refreshToken, cacheOptions);
    service._configureDio();
    return service;
  }

  void _configureDio() {
    _dio.interceptors.addAll([
      DioCacheInterceptor(options: _cacheOptions),
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Don't overwrite Authorization if it's already set (e.g., retry after refresh)
          if (!options.headers.containsKey('Authorization')) {
            final token = await getToken?.call();
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          options.headers['Content-Type'] = 'application/json';
          log('[REQUEST] ${options.method} ${options.uri}');
          return handler.next(options);
        },
        onError: (e, handler) async {
          if (e.response?.statusCode == 401 && refreshToken != null) {
            final newToken = await refreshToken?.call(await getToken?.call());
            if (newToken != null) {
              e.requestOptions.headers['Authorization'] = 'Bearer $newToken';
              final retryResponse = await _dio.fetch(e.requestOptions);
              return handler.resolve(retryResponse);
            }
          }
          return handler.next(e);
        },
      ),
    ]);
  }

  /// Sends an HTTP GET request to [path].
  ///
  /// See [DioServiceClient.get] for details.
  @override
  Future<ApiResult<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.get<T>(
        path,
        queryParameters: query,
        options: Options(headers: headers),
      );
      return ApiResult.success(response.data, statusCode: response.statusCode);
    } on DioException catch (e) {
      return ApiResult.failure(e.message, statusCode: e.response?.statusCode);
    }
  }

  /// Sends an HTTP POST request to [path].
  ///
  /// See [DioServiceClient.post] for details.
  @override
  Future<ApiResult<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.post<T>(
        path,
        data: data,
        queryParameters: query,
        options: Options(headers: headers),
      );
      return ApiResult.success(response.data, statusCode: response.statusCode);
    } on DioException catch (e) {
      return ApiResult.failure(e.message, statusCode: e.response?.statusCode);
    }
  }

  /// Sends an HTTP PUT request to [path].
  ///
  /// See [DioServiceClient.put] for details.
  @override
  Future<ApiResult<T>> put<T>(String path,
      {dynamic data,
      Map<String, dynamic>? query,
      Map<String, String>? headers}) async {
    try {
      final response = await _dio.put<T>(path,
          data: data,
          queryParameters: query,
          options: Options(headers: headers));
      return ApiResult.success(response.data, statusCode: response.statusCode);
    } on DioException catch (e) {
      return ApiResult.failure(e.message, statusCode: e.response?.statusCode);
    }
  }

  /// Sends an HTTP PATCH request to [path].
  ///
  /// See [DioServiceClient.patch] for details.
  @override
  Future<ApiResult<T>> patch<T>(String path,
      {dynamic data,
      Map<String, dynamic>? query,
      Map<String, String>? headers}) async {
    try {
      final response = await _dio.patch<T>(path,
          data: data,
          queryParameters: query,
          options: Options(headers: headers));
      return ApiResult.success(response.data, statusCode: response.statusCode);
    } on DioException catch (e) {
      return ApiResult.failure(e.message, statusCode: e.response?.statusCode);
    }
  }

  /// Sends an HTTP DELETE request to [path].
  ///
  /// See [DioServiceClient.delete] for details.
  @override
  Future<ApiResult<T>> delete<T>(String path,
      {dynamic data,
      Map<String, dynamic>? query,
      Map<String, String>? headers}) async {
    try {
      final response = await _dio.delete<T>(path,
          data: data,
          queryParameters: query,
          options: Options(headers: headers));
      return ApiResult.success(response.data, statusCode: response.statusCode);
    } on DioException catch (e) {
      return ApiResult.failure(e.message, statusCode: e.response?.statusCode);
    }
  }
}
