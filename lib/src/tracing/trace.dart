import 'package:uuid/uuid.dart';
import 'span.dart';

/// Represents a top-level trace that groups related LLM operations.
///
/// A trace contains multiple [Span]s organized in a tree hierarchy.
class Trace {
  final String id;
  final String name;
  final String? sessionId;
  final Map<String, dynamic> input;
  Map<String, dynamic>? output;
  final Map<String, dynamic> metadata;
  final List<String> tags;
  final DateTime startTime;
  DateTime? endTime;
  TraceStatus status;
  String? error;
  final List<Span> _spans;
  double? totalCostUsd;
  int totalTokens;

  List<Span> get spans => List.unmodifiable(_spans);

  /// Duration of the trace in milliseconds.
  int? get durationMs => endTime?.difference(startTime).inMilliseconds;

  Trace({
    String? id,
    required this.name,
    this.sessionId,
    this.input = const {},
    this.output,
    this.metadata = const {},
    this.tags = const [],
    DateTime? startTime,
    this.endTime,
    this.status = TraceStatus.running,
    this.error,
    this.totalCostUsd,
    this.totalTokens = 0,
  })  : id = id ?? const Uuid().v4(),
        startTime = startTime ?? DateTime.now(),
        _spans = [];

  /// Start a new span within this trace.
  Span startSpan({
    required String name,
    SpanType type = SpanType.chain,
    Map<String, dynamic> input = const {},
    Map<String, dynamic>? metadata,
    String? parentSpanId,
  }) {
    final span = Span(
      traceId: id,
      name: name,
      type: type,
      input: input,
      metadata: metadata ?? {},
      parentSpanId: parentSpanId,
    );
    _spans.add(span);
    return span;
  }

  /// End this trace with the given output.
  void end({
    Map<String, dynamic>? output,
    String? error,
  }) {
    endTime = DateTime.now();
    if (output != null) this.output = output;
    if (error != null) {
      this.error = error;
      status = TraceStatus.error;
    } else {
      status = TraceStatus.completed;
    }

    // Aggregate costs and tokens from spans
    totalCostUsd = 0;
    totalTokens = 0;
    for (final span in _spans) {
      totalCostUsd = (totalCostUsd ?? 0) + (span.costUsd ?? 0);
      totalTokens += span.totalTokens;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'session_id': sessionId,
    'input': input,
    'output': output,
    'metadata': metadata,
    'tags': tags,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime?.toIso8601String(),
    'duration_ms': durationMs,
    'status': status.name,
    'error': error,
    'total_cost_usd': totalCostUsd,
    'total_tokens': totalTokens,
    'spans': _spans.map((s) => s.toJson()).toList(),
  };

  factory Trace.fromJson(Map<String, dynamic> json) {
    final trace = Trace(
      id: json['id'] as String,
      name: json['name'] as String,
      sessionId: json['session_id'] as String?,
      input: json['input'] as Map<String, dynamic>? ?? {},
      output: json['output'] as Map<String, dynamic>?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      tags: (json['tags'] as List?)?.cast<String>() ?? [],
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : null,
      status: TraceStatus.values.byName(json['status'] as String),
      error: json['error'] as String?,
      totalCostUsd: (json['total_cost_usd'] as num?)?.toDouble(),
      totalTokens: json['total_tokens'] as int? ?? 0,
    );
    if (json['spans'] != null) {
      for (final spanJson in json['spans'] as List) {
        trace._spans.add(Span.fromJson(spanJson as Map<String, dynamic>));
      }
    }
    return trace;
  }

  @override
  String toString() =>
      'Trace($name, ${status.name}, ${_spans.length} spans, ${durationMs}ms)';
}

/// Status of a trace.
enum TraceStatus { running, completed, error }
