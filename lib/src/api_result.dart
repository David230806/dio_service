class ApiResult<T> {
  final T? data;
  final String? error;
  final int? statusCode;

  bool get isSuccess => error == null;

  const ApiResult.success(this.data, {this.statusCode}) : error = null;
  const ApiResult.failure(this.error, {this.statusCode}) : data = null;
}
