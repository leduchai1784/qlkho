sealed class Result<T> {
  const Result();
  R fold<R>(R Function(T data) onSuccess, R Function(Object error) onFailure);
}

class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;

  @override
  R fold<R>(R Function(T data) onSuccess, R Function(Object error) onFailure) =>
      onSuccess(data);
}

class FailureResult<T> extends Result<T> {
  const FailureResult(this.error);
  final Object error;

  @override
  R fold<R>(R Function(T data) onSuccess, R Function(Object error) onFailure) =>
      onFailure(error);
}

