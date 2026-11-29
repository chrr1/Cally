/// Sealed-style API Result wrapper for safe network responses
abstract class ApiResult<T> {
  const ApiResult();

  const factory ApiResult.success(T data, {int statusCode}) = ApiSuccess<T>;
  const factory ApiResult.failure(String message, {int? statusCode, dynamic error}) = ApiFailure<T>;

  bool get isSuccess => this is ApiSuccess<T>;
  bool get isFailure => this is ApiFailure<T>;

  T? get dataOrNull => this is ApiSuccess<T> ? (this as ApiSuccess<T>).data : null;
  String? get errorMessageOrNull => this is ApiFailure<T> ? (this as ApiFailure<T>).message : null;

  R when<R>({
    required R Function(T data) success,
    required R Function(String message, int? statusCode) failure,
  }) {
    if (this is ApiSuccess<T>) {
      final s = this as ApiSuccess<T>;
      return success(s.data);
    } else if (this is ApiFailure<T>) {
      final f = this as ApiFailure<T>;
      return failure(f.message, f.statusCode);
    }
    throw StateError('Unknown ApiResult state: $this');
  }
}

class ApiSuccess<T> extends ApiResult<T> {
  final T data;
  final int statusCode;

  const ApiSuccess(this.data, {this.statusCode = 200});
}

class ApiFailure<T> extends ApiResult<T> {
  final String message;
  final int? statusCode;
  final dynamic error;

  const ApiFailure(this.message, {this.statusCode, this.error});
}
