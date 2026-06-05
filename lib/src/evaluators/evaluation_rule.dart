import 'package:uuid/uuid.dart';
import '../evaluators/evaluator.dart';

/// Auto-scoring rule that runs an evaluator on every new trace.
class EvaluationRule {
  final String id;
  final String name;
  final Evaluator evaluator;
  final EvaluationTarget target;
  final bool enabled;
  final double samplingRate;
  final DateTime createdAt;

  EvaluationRule({
    String? id,
    required this.name,
    required this.evaluator,
    this.target = EvaluationTarget.output,
    this.enabled = true,
    this.samplingRate = 1.0,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// Whether this rule should be applied (based on sampling rate).
  bool shouldApply() {
    if (!enabled) return false;
    if (samplingRate >= 1.0) return true;
    return DateTime.now().microsecond / 1000000 < samplingRate;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'evaluator': evaluator.name,
    'target': target.name,
    'enabled': enabled,
    'sampling_rate': samplingRate,
    'created_at': createdAt.toIso8601String(),
  };
}

/// What part of a trace to evaluate.
enum EvaluationTarget { input, output, inputAndOutput }
