/// Result of an evaluator run.
class EvaluatorResult {
  /// Name/key of the evaluator.
  final String key;

  /// Numeric score (0.0 - 1.0 for boolean/normalized, or raw value).
  final double score;

  /// Human-readable comment explaining the score.
  final String? comment;

  /// Detailed reasoning (for LLM-as-judge evaluators).
  final String? reasoning;

  /// Whether this is a passing result.
  final bool passed;

  /// Additional metadata about the evaluation.
  final Map<String, dynamic> metadata;

  /// How long the evaluation took in milliseconds.
  final int? durationMs;

  const EvaluatorResult({
    required this.key,
    required this.score,
    this.comment,
    this.reasoning,
    bool? passed,
    this.metadata = const {},
    this.durationMs,
  }) : passed = passed ?? score >= 0.5;

  Map<String, dynamic> toJson() => {
    'key': key,
    'score': score,
    'comment': comment,
    'reasoning': reasoning,
    'passed': passed,
    'metadata': metadata,
    'duration_ms': durationMs,
  };

  factory EvaluatorResult.fromJson(Map<String, dynamic> json) {
    return EvaluatorResult(
      key: json['key'] as String,
      score: (json['score'] as num).toDouble(),
      comment: json['comment'] as String?,
      reasoning: json['reasoning'] as String?,
      passed: json['passed'] as bool?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      durationMs: json['duration_ms'] as int?,
    );
  }

  @override
  String toString() =>
      'EvaluatorResult($key: $score${passed ? ' ✓' : ' ✗'}${comment != null ? ' - $comment' : ''})';
}
