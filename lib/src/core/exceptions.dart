/// Base exception for all LangLens SDK errors.
class LangLensException implements Exception {
  final String message;
  final dynamic cause;
  final StackTrace? stackTrace;

  const LangLensException(this.message, {this.cause, this.stackTrace});

  @override
  String toString() => 'LangLensException: $message${cause != null ? ' (caused by: $cause)' : ''}';
}

/// Thrown when an LLM provider returns an error.
class LlmProviderException extends LangLensException {
  final String provider;
  final int? statusCode;

  const LlmProviderException(
    super.message, {
    required this.provider,
    this.statusCode,
    super.cause,
    super.stackTrace,
  });

  @override
  String toString() =>
      'LlmProviderException[$provider]: $message${statusCode != null ? ' (HTTP $statusCode)' : ''}';
}

/// Thrown when a provider is not registered.
class ProviderNotFoundException extends LangLensException {
  final String provider;

  const ProviderNotFoundException(this.provider)
      : super('Provider "$provider" not found. Register it with client.registerProvider().');
}

/// Thrown when an evaluator fails.
class EvaluatorException extends LangLensException {
  final String evaluatorName;

  const EvaluatorException(
    super.message, {
    required this.evaluatorName,
    super.cause,
    super.stackTrace,
  });

  @override
  String toString() => 'EvaluatorException[$evaluatorName]: $message';
}

/// Thrown when dataset operations fail.
class DatasetException extends LangLensException {
  const DatasetException(super.message, {super.cause, super.stackTrace});
}

/// Thrown when storage operations fail.
class StorageException extends LangLensException {
  const StorageException(super.message, {super.cause, super.stackTrace});
}

/// Thrown when configuration is invalid.
class ConfigurationException extends LangLensException {
  const ConfigurationException(super.message);
}

/// Thrown when a request times out.
class TimeoutException extends LangLensException {
  final Duration duration;

  TimeoutException(this.duration)
      : super('Request timed out after ${duration.inSeconds}s');
}

/// Thrown when rate limiting is encountered.
class RateLimitException extends LlmProviderException {
  final Duration? retryAfter;

  const RateLimitException({
    required super.provider,
    this.retryAfter,
    super.statusCode = 429,
  }) : super('Rate limit exceeded');
}
