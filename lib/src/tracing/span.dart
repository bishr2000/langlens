import 'package:uuid/uuid.dart';

/// Represents a single operation within a trace (e.g., LLM call, chain step).
class Span {
  final String id;
  final String traceId;
  final String? parentSpanId;
  final String name;
  final SpanType type;
  final Map<String, dynamic> input;
  Map<String, dynamic>? output;
  final Map<String, dynamic> metadata;
  final DateTime startTime;
  DateTime? endTime;
  SpanStatus status;
  String? error;

  // LLM-specific fields
  String? model;
  int promptTokens;
  int completionTokens;
  int get totalTokens => promptTokens + completionTokens;
  double? costUsd;
  String? finishReason;

  /// Duration in milliseconds.
  int? get durationMs => endTime?.difference(startTime).inMilliseconds;

  Span({
    String? id,
    required this.traceId,
    this.parentSpanId,
    required this.name,
    this.type = SpanType.chain,
    this.input = const {},
    this.output,
    this.metadata = const {},
    DateTime? startTime,
    this.endTime,
    this.status = SpanStatus.running,
    this.error,
    this.model,
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.costUsd,
    this.finishReason,
  })  : id = id ?? const Uuid().v4(),
        startTime = startTime ?? DateTime.now();

  /// End this span with output data.
  void end({
    Map<String, dynamic>? output,
    String? error,
    String? model,
    int? promptTokens,
    int? completionTokens,
    double? costUsd,
    String? finishReason,
  }) {
    endTime = DateTime.now();
    if (output != null) this.output = output;
    if (model != null) this.model = model;
    if (promptTokens != null) this.promptTokens = promptTokens;
    if (completionTokens != null) this.completionTokens = completionTokens;
    if (costUsd != null) this.costUsd = costUsd;
    if (finishReason != null) this.finishReason = finishReason;

    if (error != null) {
      this.error = error;
      status = SpanStatus.error;
    } else {
      status = SpanStatus.completed;
    }
  }

  /// Create a child span nested under this span.
  Span startChild({
    required String name,
    SpanType type = SpanType.chain,
    Map<String, dynamic> input = const {},
    Map<String, dynamic>? metadata,
  }) {
    return Span(
      traceId: traceId,
      parentSpanId: id,
      name: name,
      type: type,
      input: input,
      metadata: metadata ?? {},
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'trace_id': traceId,
    'parent_span_id': parentSpanId,
    'name': name,
    'type': type.name,
    'input': input,
    'output': output,
    'metadata': metadata,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime?.toIso8601String(),
    'duration_ms': durationMs,
    'status': status.name,
    'error': error,
    'model': model,
    'prompt_tokens': promptTokens,
    'completion_tokens': completionTokens,
    'total_tokens': totalTokens,
    'cost_usd': costUsd,
    'finish_reason': finishReason,
  };

  factory Span.fromJson(Map<String, dynamic> json) {
    return Span(
      id: json['id'] as String,
      traceId: json['trace_id'] as String,
      parentSpanId: json['parent_span_id'] as String?,
      name: json['name'] as String,
      type: SpanType.values.byName(json['type'] as String),
      input: json['input'] as Map<String, dynamic>? ?? {},
      output: json['output'] as Map<String, dynamic>?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : null,
      status: SpanStatus.values.byName(json['status'] as String),
      error: json['error'] as String?,
      model: json['model'] as String?,
      promptTokens: json['prompt_tokens'] as int? ?? 0,
      completionTokens: json['completion_tokens'] as int? ?? 0,
      costUsd: (json['cost_usd'] as num?)?.toDouble(),
      finishReason: json['finish_reason'] as String?,
    );
  }

  @override
  String toString() =>
      'Span($name, ${type.name}, ${status.name}, ${durationMs}ms)';
}

/// Type of span operation.
enum SpanType {
  /// A chain/pipeline step.
  chain,
  /// An LLM generation call.
  generation,
  /// A tool/function call.
  tool,
  /// A retrieval operation.
  retrieval,
  /// An embedding operation.
  embedding,
  /// A prompt template rendering.
  prompt,
  /// A generic operation.
  generic,
}

/// Status of a span.
enum SpanStatus { running, completed, error }
