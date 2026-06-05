import 'package:uuid/uuid.dart';

/// Represents a single LLM run (a complete invocation with input/output).
///
/// Runs are a higher-level concept than spans, representing a full
/// chain or agent execution that may contain multiple spans.
class Run {
  final String id;
  final String name;
  final RunType type;
  final String? traceId;
  final String? parentRunId;
  final Map<String, dynamic> input;
  Map<String, dynamic>? output;
  final Map<String, dynamic> metadata;
  final List<String> tags;
  final DateTime startTime;
  DateTime? endTime;
  RunStatus status;
  String? error;

  // Metrics
  int totalTokens;
  double? totalCostUsd;
  int? latencyMs;

  // Feedback
  final List<Map<String, dynamic>> feedbacks;

  Run({
    String? id,
    required this.name,
    this.type = RunType.chain,
    this.traceId,
    this.parentRunId,
    this.input = const {},
    this.output,
    this.metadata = const {},
    this.tags = const [],
    DateTime? startTime,
    this.endTime,
    this.status = RunStatus.running,
    this.error,
    this.totalTokens = 0,
    this.totalCostUsd,
    this.latencyMs,
  })  : id = id ?? const Uuid().v4(),
        startTime = startTime ?? DateTime.now(),
        feedbacks = [];

  void end({Map<String, dynamic>? output, String? error}) {
    endTime = DateTime.now();
    latencyMs = endTime!.difference(startTime).inMilliseconds;
    if (output != null) this.output = output;
    if (error != null) {
      this.error = error;
      status = RunStatus.error;
    } else {
      status = RunStatus.completed;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'trace_id': traceId,
    'parent_run_id': parentRunId,
    'input': input,
    'output': output,
    'metadata': metadata,
    'tags': tags,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime?.toIso8601String(),
    'status': status.name,
    'error': error,
    'total_tokens': totalTokens,
    'total_cost_usd': totalCostUsd,
    'latency_ms': latencyMs,
    'feedbacks': feedbacks,
  };

  factory Run.fromJson(Map<String, dynamic> json) {
    final run = Run(
      id: json['id'] as String,
      name: json['name'] as String,
      type: RunType.values.byName(json['type'] as String),
      traceId: json['trace_id'] as String?,
      parentRunId: json['parent_run_id'] as String?,
      input: json['input'] as Map<String, dynamic>? ?? {},
      output: json['output'] as Map<String, dynamic>?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      tags: (json['tags'] as List?)?.cast<String>() ?? [],
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : null,
      status: RunStatus.values.byName(json['status'] as String),
      error: json['error'] as String?,
      totalTokens: json['total_tokens'] as int? ?? 0,
      totalCostUsd: (json['total_cost_usd'] as num?)?.toDouble(),
      latencyMs: json['latency_ms'] as int?,
    );
    if (json['feedbacks'] != null) {
      run.feedbacks.addAll(
        (json['feedbacks'] as List).cast<Map<String, dynamic>>(),
      );
    }
    return run;
  }
}

enum RunType { chain, llm, tool, retrieval, agent }
enum RunStatus { running, completed, error }
