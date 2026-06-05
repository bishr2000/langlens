import 'evaluator_result.dart';

/// Base class for all evaluators.
///
/// Evaluators score LLM outputs based on various criteria:
/// - Heuristic evaluators use rules (keyword matching, regex, etc.)
/// - LLM-as-judge evaluators use another LLM to assess quality
/// - Safety evaluators check for harmful content
abstract class Evaluator {
  /// Unique name of this evaluator.
  String get name;

  /// Human-readable description.
  String get description;

  /// Whether this evaluator requires an expected output.
  bool get requiresExpectedOutput => false;

  /// Whether this evaluator requires an LLM provider.
  bool get requiresLlm => false;

  /// Evaluate the given input/output pair.
  ///
  /// [input] - The original input/query.
  /// [output] - The LLM's output/response.
  /// [expectedOutput] - The expected/reference output (if available).
  /// [metadata] - Additional context for the evaluation.
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  });
}

/// A custom evaluator defined by a scoring function.
class FunctionEvaluator extends Evaluator {
  @override
  final String name;

  @override
  final String description;

  final Future<EvaluatorResult> Function({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) _evaluateFn;

  FunctionEvaluator({
    required this.name,
    this.description = 'Custom function evaluator',
    required Future<EvaluatorResult> Function({
      required String input,
      required String output,
      String? expectedOutput,
      Map<String, dynamic>? metadata,
    }) evaluateFn,
  }) : _evaluateFn = evaluateFn;

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) {
    return _evaluateFn(
      input: input,
      output: output,
      expectedOutput: expectedOutput,
      metadata: metadata,
    );
  }
}
