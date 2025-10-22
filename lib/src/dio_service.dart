import 'api_result.dart';

/// Provides the current access token used for authenticated requests.
typedef TokenProvider = Future<String?> Function();

/// Refreshes the access token when a 401 is returned.
///
/// The current/expired token value is provided to assist refresh logic.
typedef TokenRefresher = Future<String?> Function(String? refreshToken);

/// Thin, testable contract for network operations supported by [DioService].
///
/// Prefer depending on this abstraction in your code to simplify mocking and
/// facilitate swapping implementations if needed.
abstract class DioService {
  /// Base URL used to resolve relative request paths.
  String get baseUrl;

  /// Sends an HTTP GET request to [path].
  ///
  /// - [query]: optional query parameters appended to the URL.
  /// - [headers]: optional request headers merged with defaults/interceptors.
  /// - Returns: [ApiResult] containing the decoded response body on success
  ///   or an error description and status code on failure.
  Future<ApiResult<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  });

  /// Sends an HTTP POST request to [path].
  ///
  /// - [data]: the request payload. It will be JSON-encoded by Dio when a
  ///   JSON content-type is set.
  /// - [query]: optional query parameters appended to the URL.
  /// - [headers]: optional request headers merged with defaults/interceptors.
  Future<ApiResult<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  });

  /// Sends an HTTP PUT request to [path].
  ///
  /// - [data]: the request payload. It will be JSON-encoded by Dio when a
  ///   JSON content-type is set.
  /// - [query]: optional query parameters appended to the URL.
  /// - [headers]: optional request headers merged with defaults/interceptors.
  Future<ApiResult<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  });

  /// Sends an HTTP PATCH request to [path].
  ///
  /// - [data]: the request payload. It will be JSON-encoded by Dio when a
  ///   JSON content-type is set.
  /// - [query]: optional query parameters appended to the URL.
  /// - [headers]: optional request headers merged with defaults/interceptors.
  Future<ApiResult<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  });

  /// Sends an HTTP DELETE request to [path].
  ///
  /// - [data]: optional payload for delete requests.
  /// - [query]: optional query parameters appended to the URL.
  /// - [headers]: optional request headers merged with defaults/interceptors.
  Future<ApiResult<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  });
}
