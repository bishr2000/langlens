import 'chat_message.dart';

/// Represents a response from an LLM provider.
class LlmResponse {
  /// Unique ID of this response.
  final String id;

  /// The provider that generated this response.
  final String provider;

  /// The model used.
  final String model;

  /// The generated message.
  final ChatMessage message;

  /// Number of tokens in the prompt.
  final int promptTokens;

  /// Number of tokens in the completion.
  final int completionTokens;

  /// Total tokens used.
  int get totalTokens => promptTokens + completionTokens;

  /// Estimated cost in USD.
  final double? costUsd;

  /// Latency of the request in milliseconds.
  final int latencyMs;

  /// The finish reason (e.g., 'stop', 'length', 'tool_calls').
  final String? finishReason;

  /// Raw response data from the provider.
  final Map<String, dynamic>? rawResponse;

  /// Timestamp when the response was created.
  final DateTime createdAt;

  const LlmResponse({
    required this.id,
    required this.provider,
    required this.model,
    required this.message,
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.costUsd,
    this.latencyMs = 0,
    this.finishReason,
    this.rawResponse,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'provider': provider,
    'model': model,
    'message': message.toJson(),
    'prompt_tokens': promptTokens,
    'completion_tokens': completionTokens,
    'total_tokens': totalTokens,
    'cost_usd': costUsd,
    'latency_ms': latencyMs,
    'finish_reason': finishReason,
    'created_at': createdAt.toIso8601String(),
  };

  @override
  String toString() =>
      'LlmResponse($model, ${totalTokens}tok, ${latencyMs}ms'
      '${costUsd != null ? ', \$$costUsd' : ''})';
}

/// Represents a streaming chunk from an LLM provider.
class LlmStreamChunk {
  final String id;
  final String? content;
  final String? finishReason;
  final int index;

  const LlmStreamChunk({
    required this.id,
    this.content,
    this.finishReason,
    this.index = 0,
  });
}
