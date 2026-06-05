import '../evaluator.dart';
import '../evaluator_result.dart';

/// A flexible heuristic evaluator defined by a custom scoring function.
class CustomHeuristicEvaluator extends Evaluator {
  @override
  final String name;

  @override
  final String description;

  final double Function(String input, String output, String? expectedOutput) _scoreFn;

  CustomHeuristicEvaluator({
    required this.name,
    this.description = 'Custom heuristic evaluator',
    required double Function(String input, String output, String? expectedOutput) scoreFn,
  }) : _scoreFn = scoreFn;

  @override
  Future<EvaluatorResult> evaluate({
    required String input,
    required String output,
    String? expectedOutput,
    Map<String, dynamic>? metadata,
  }) async {
    final stopwatch = Stopwatch()..start();
    final score = _scoreFn(input, output, expectedOutput);
    stopwatch.stop();

    return EvaluatorResult(
      key: name,
      score: score.clamp(0.0, 1.0),
      comment: 'Custom score: ${score.toStringAsFixed(3)}',
      durationMs: stopwatch.elapsedMilliseconds,
    );
  }
}
